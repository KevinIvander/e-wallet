require 'rails_helper'

RSpec.describe WalletsController, type: :controller do
  let(:user) { User.create!(name: "Test User", email: "test@example.com", password: "password") }
  let(:wallet) { user.wallet }
  let!(:tokens) { JwtService.generate_tokens(user) }
  let!(:session_record) do
    session = user.sessions.build(expires_at: tokens[:expires_at])
    session.set_tokens(tokens[:access_token], tokens[:refresh_token])
    session.save!
    session
  end
  
  before do
    # Set Authorization header for JWT authentication
    request.headers['Authorization'] = "Bearer #{tokens[:access_token]}"
  end

  describe 'POST #deposit' do
    it 'successfully deposits money' do
      post :deposit, params: { id: wallet.id, amount: 100 }
      
      expect(response).to have_http_status(:ok)
      
      json_response = JSON.parse(response.body)
      expect(json_response['message']).to eq('Deposit successful')
      expect(json_response['transaction']['type']).to eq('Deposit')
      expect(json_response['transaction']['amount']).to eq("100.0")
      
      wallet.reload
      expect(wallet.balance).to eq(100.0)
    end

    it 'returns error for invalid amount' do
      post :deposit, params: { id: wallet.id, amount: -50 }
      
      expect(response).to have_http_status(:unprocessable_entity)
      
      json_response = JSON.parse(response.body)
      expect(json_response['error']).to include('Amount must be a positive number')
    end

    it 'requires authentication' do
      request.headers['Authorization'] = nil
      
      post :deposit, params: { id: wallet.id, amount: 100 }
      
      expect(response).to have_http_status(:unauthorized)
      
      json_response = JSON.parse(response.body)
      expect(json_response['error']).to eq('Token required')
    end

    it 'returns error for invalid JWT token' do
      request.headers['Authorization'] = "Bearer invalid_token"
      
      post :deposit, params: { id: wallet.id, amount: 100 }
      
      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'POST #withdraw' do
    before do
      wallet.update!(balance: 500)
    end

    it 'successfully withdraws money' do
      post :withdraw, params: { id: wallet.id, amount: 100 }
      
      expect(response).to have_http_status(:ok)
      
      json_response = JSON.parse(response.body)
      expect(json_response['message']).to eq('Withdrawal successful')
      expect(json_response['transaction']['type']).to eq('Withdraw')
      
      wallet.reload
      expect(wallet.balance).to eq(400.0)
    end

    it 'returns error for insufficient funds' do
      post :withdraw, params: { id: wallet.id, amount: 600 }
      
      expect(response).to have_http_status(:unprocessable_entity)
      
      json_response = JSON.parse(response.body)
      expect(json_response['error']).to include('Insufficient balance')
    end
  end

  describe 'POST #transfer' do
    let(:user2) { User.create!(name: "User 2", email: "user2@example.com", password: "password") }
    let(:wallet2) { user2.wallet }
    
    before do
      wallet.update!(balance: 500)
    end

    it 'successfully transfers money' do
      post :transfer, params: { 
        id: wallet.id, 
        target_wallet_id: wallet2.id, 
        amount: 150 
      }
      
      expect(response).to have_http_status(:ok)
      
      json_response = JSON.parse(response.body)
      expect(json_response['message']).to eq('Transfer successful')
      expect(json_response['transaction']['type']).to eq('Transfer')
      
      wallet.reload
      wallet2.reload
      expect(wallet.balance).to eq(350.0)
      expect(wallet2.balance).to eq(150.0)
    end

    it 'returns error for non-existent target wallet' do
      post :transfer, params: { 
        id: wallet.id, 
        target_wallet_id: 99999, 
        amount: 150 
      }
      
      expect(response).to have_http_status(:unprocessable_entity)
      
      json_response = JSON.parse(response.body)
      expect(json_response['error']).to eq('Target wallet not found')
    end

    it 'returns error when source and target are the same' do
      post :transfer, params: { 
        id: wallet.id, 
        target_wallet_id: wallet.id, 
        amount: 150 
      }
      
      expect(response).to have_http_status(:unprocessable_entity)
      
      json_response = JSON.parse(response.body)
      expect(json_response['error']).to include('cannot be the same')
    end
  end
end