require 'rails_helper'

RSpec.describe StockPricesController, type: :controller do
  include AuthenticationHelpers

  let(:auth_data) { create_authenticated_user }
  let(:user) { auth_data[:user] }
  let(:mock_client) { instance_double(LatestStockPrice::Client) }

  before do
    allow(LatestStockPrice).to receive(:client).and_return(mock_client)
    request.headers.merge!(auth_data[:headers])
  end

  describe 'GET #equities' do
    it 'successfully returns all stock equities' do
      mock_data = [
        { 'symbol' => 'AAPL', 'name' => 'Apple Inc.' },
        { 'symbol' => 'GOOGL', 'name' => 'Alphabet Inc.' }
      ]
      
      allow(mock_client).to receive(:equity_all).and_return(mock_data)
      
      get :equities
      
      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      expect(json_response['success']).to be true
      expect(json_response['data']).to eq(mock_data)
      expect(json_response['message']).to include('Successfully retrieved all stock equities')
    end

    it 'handles API errors' do
      allow(mock_client).to receive(:equity_all).and_raise(LatestStockPrice::ApiError.new('API Error'))
      
      get :equities
      
      expect(response).to have_http_status(:service_unavailable)
      json_response = JSON.parse(response.body)
      expect(json_response['success']).to be false
      expect(json_response['error']).to include('API Error')
    end

    it 'handles configuration errors' do
      allow(LatestStockPrice).to receive(:client).and_raise(ArgumentError.new('RapidAPI key is required'))
      
      get :equities
      
      expect(response).to have_http_status(:unprocessable_entity)
      json_response = JSON.parse(response.body)
      expect(json_response['success']).to be false
      expect(json_response['error']).to include('Configuration Error')
    end
  end

  describe 'GET #price' do
    it 'successfully returns price for a single symbol' do
      symbol = 'AAPL'
      mock_data = { 'symbol' => 'AAPL', 'price' => 150.25 }
      
      allow(mock_client).to receive(:price).with(symbol).and_return(mock_data)
      
      get :price, params: { symbol: symbol }
      
      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      expect(json_response['success']).to be true
      expect(json_response['data']).to eq(mock_data)
      expect(json_response['symbol']).to eq(symbol)
    end

    it 'returns error when symbol is missing' do
      get :price, params: { symbol: '' }
      
      expect(response).to have_http_status(:bad_request)
      json_response = JSON.parse(response.body)
      expect(json_response['success']).to be false
      expect(json_response['error']).to eq('Stock symbol is required')
    end

    it 'converts symbol to uppercase' do
      symbol = 'aapl'
      mock_data = { 'symbol' => 'AAPL', 'price' => 150.25 }
      
      expect(mock_client).to receive(:price).with('AAPL').and_return(mock_data)
      
      get :price, params: { symbol: symbol }
      
      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      expect(json_response['symbol']).to eq('AAPL')
    end
  end

  describe 'POST #prices' do
    it 'successfully returns prices for multiple symbols' do
      symbols = ['AAPL', 'GOOGL']
      mock_data = [
        { 'symbol' => 'AAPL', 'price' => 150.25 },
        { 'symbol' => 'GOOGL', 'price' => 2500.00 }
      ]
      
      allow(mock_client).to receive(:prices).with(symbols).and_return(mock_data)
      
      post :prices, params: { symbols: symbols }
      
      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      expect(json_response['success']).to be true
      expect(json_response['data']).to eq(mock_data)
      expect(json_response['count']).to eq(2)
    end

    it 'returns error when symbols array is missing' do
      post :prices, params: {}
      
      expect(response).to have_http_status(:bad_request)
      json_response = JSON.parse(response.body)
      expect(json_response['success']).to be false
      expect(json_response['error']).to eq('Symbols array is required')
    end

    it 'returns error when symbols array is empty' do
      post :prices, params: { symbols: [] }
      
      expect(response).to have_http_status(:bad_request)
      json_response = JSON.parse(response.body)
      expect(json_response['success']).to be false
      expect(json_response['error']).to eq('At least one symbol is required')
    end
  end

  describe 'GET #all' do
    it 'successfully returns all stock prices' do
      mock_data = [
        { 'symbol' => 'AAPL', 'price' => 150.25 },
        { 'symbol' => 'GOOGL', 'price' => 2500.00 }
      ]
      
      allow(mock_client).to receive(:price_all).and_return(mock_data)
      
      get :all
      
      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      expect(json_response['success']).to be true
      expect(json_response['data']).to eq(mock_data)
      expect(json_response['count']).to eq(2)
    end
  end

  describe 'GET #portfolio' do
    it 'returns empty portfolio when user has no stock transactions' do
      get :portfolio
      
      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      expect(json_response['success']).to be true
      expect(json_response['data']).to eq([])
      expect(json_response['count']).to eq(0)
      expect(json_response['message']).to include('No stock portfolio found')
    end
  end

  describe 'GET #watchlist' do
    context 'with existing stocks in system' do
      let!(:stock1) { Stock.create!(symbol: 'AAPL', name: 'Apple Inc.') }
      let!(:stock2) { Stock.create!(symbol: 'GOOGL', name: 'Alphabet Inc.') }

      it 'successfully returns watchlist prices' do
        mock_data = [
          { 'symbol' => 'AAPL', 'price' => 150.25 },
          { 'symbol' => 'GOOGL', 'price' => 2500.00 }
        ]
        
        allow(mock_client).to receive(:prices).with(['AAPL', 'GOOGL']).and_return(mock_data)
        
        get :watchlist
        
        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        expect(json_response['success']).to be true
        expect(json_response['count']).to eq(2)
        expect(json_response['symbols']).to contain_exactly('AAPL', 'GOOGL')
        
        # Check enhanced data
        enhanced_data = json_response['data']
        expect(enhanced_data).to be_present
        expect(enhanced_data.first).to have_key('local_name')
        expect(enhanced_data.first).to have_key('wallet_balance')
      end
    end

    context 'with no stocks in system' do
      it 'returns empty watchlist' do
        get :watchlist
        
        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        expect(json_response['success']).to be true
        expect(json_response['data']).to eq([])
        expect(json_response['count']).to eq(0)
        expect(json_response['message']).to include('No stocks found in system watchlist')
      end
    end
  end

  describe 'authentication' do
    it 'requires authentication for all endpoints' do
      # Remove authentication header
      request.headers['Authorization'] = nil
      
      get :equities
      expect(response).to have_http_status(:unauthorized)
      
      get :price, params: { symbol: 'AAPL' }
      expect(response).to have_http_status(:unauthorized)
      
      post :prices, params: { symbols: ['AAPL'] }
      expect(response).to have_http_status(:unauthorized)
      
      get :all
      expect(response).to have_http_status(:unauthorized)
      
      get :portfolio
      expect(response).to have_http_status(:unauthorized)
      
      get :watchlist
      expect(response).to have_http_status(:unauthorized)
    end
  end
end