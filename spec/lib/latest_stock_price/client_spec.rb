require 'rails_helper'
require 'webmock/rspec'

RSpec.describe LatestStockPrice::Client do
  let(:api_key) { 'test-api-key' }
  let(:client) { LatestStockPrice::Client.new(api_key) }

  before do
    WebMock.disable_net_connect!(allow_localhost: true)
  end

  describe '#initialize' do
    it 'requires an API key' do
      # Ensure ENV variable is cleared for this test
      original_key = ENV['RAPIDAPI_KEY']
      ENV['RAPIDAPI_KEY'] = nil
      
      expect {
        LatestStockPrice::Client.new(nil)
      }.to raise_error(ArgumentError, 'RapidAPI key is required')
      
      # Restore original value
      ENV['RAPIDAPI_KEY'] = original_key
    end

    it 'uses environment variable if no key provided' do
      ENV['RAPIDAPI_KEY'] = 'env-api-key'
      
      client = LatestStockPrice::Client.new
      expect(client.instance_variable_get(:@api_key)).to eq('env-api-key')
      
      ENV.delete('RAPIDAPI_KEY')
    end
  end

  describe '#price' do
    it 'fetches price for a single stock symbol' do
      stub_request(:get, "https://latest-stock-price.p.rapidapi.com/any?Identifier=AAPL")
        .with(
          headers: {
            'X-RapidAPI-Key' => api_key,
            'X-RapidAPI-Host' => 'latest-stock-price.p.rapidapi.com'
          }
        )
        .to_return(
          status: 200,
          body: '[{"symbol": "AAPL", "price": 150.00}]',
          headers: { 'Content-Type' => 'application/json' }
        )

      result = client.price('AAPL')
      
      expect(result).to be_an(Array)
      expect(result.first['symbol']).to eq('AAPL')
      expect(result.first['price']).to eq(150.00)
    end

    it 'handles API errors' do
      stub_request(:get, "https://latest-stock-price.p.rapidapi.com/any?Identifier=INVALID")
        .to_return(status: 404, body: 'Not Found')

      expect {
        client.price('INVALID')
      }.to raise_error(LatestStockPrice::ApiError, /API request failed: 404/)
    end
  end

  describe '#prices' do
    it 'fetches prices for multiple stock symbols' do
      symbols = ['AAPL', 'GOOGL', 'MSFT']
      
      stub_request(:get, "https://latest-stock-price.p.rapidapi.com/any?Identifier=AAPL,GOOGL,MSFT")
        .with(
          headers: {
            'X-RapidAPI-Key' => api_key,
            'X-RapidAPI-Host' => 'latest-stock-price.p.rapidapi.com'
          }
        )
        .to_return(
          status: 200,
          body: '[
            {"symbol": "AAPL", "price": 150.00},
            {"symbol": "GOOGL", "price": 2800.00},
            {"symbol": "MSFT", "price": 300.00}
          ]',
          headers: { 'Content-Type' => 'application/json' }
        )

      result = client.prices(symbols)
      
      expect(result).to be_an(Array)
      expect(result.length).to eq(3)
      expect(result.map { |r| r['symbol'] }).to contain_exactly('AAPL', 'GOOGL', 'MSFT')
    end
  end

  describe '#price_all' do
    it 'fetches all available stock prices' do
      stub_request(:get, "https://latest-stock-price.p.rapidapi.com/any")
        .with(
          headers: {
            'X-RapidAPI-Key' => api_key,
            'X-RapidAPI-Host' => 'latest-stock-price.p.rapidapi.com'
          }
        )
        .to_return(
          status: 200,
          body: '[
            {"symbol": "AAPL", "price": 150.00},
            {"symbol": "GOOGL", "price": 2800.00}
          ]',
          headers: { 'Content-Type' => 'application/json' }
        )

      result = client.price_all
      
      expect(result).to be_an(Array)
      expect(result.length).to eq(2)
    end
  end

  describe 'error handling' do
    it 'handles JSON parse errors' do
      stub_request(:get, "https://latest-stock-price.p.rapidapi.com/any?Identifier=AAPL")
        .to_return(status: 200, body: 'invalid json')

      expect {
        client.price('AAPL')
      }.to raise_error(LatestStockPrice::ParseError, /Failed to parse API response/)
    end
  end
end