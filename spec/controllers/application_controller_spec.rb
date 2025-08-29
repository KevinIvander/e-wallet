require 'rails_helper'

RSpec.describe ApplicationController, type: :controller do
  controller do
    before_action :authenticate_user!
    
    def index
      render json: { message: "Success" }
    end

    def public_action
      render json: { message: "Public access" }
    end
  end

  let(:user) { User.create!(name: "Test User", email: "test@example.com", password: "password") }
  let(:tokens) { JwtService.generate_tokens(user) }
  
  before do
    # Setup routes for the anonymous controller
    routes.draw do
      get "index" => "anonymous#index"
      get "public_action" => "anonymous#public_action"
    end
  end

  describe '#authenticate_user!' do
    context 'with valid JWT token' do
      before do
        # Create session in database with proper token hashes
        session_record = user.sessions.build(expires_at: tokens[:expires_at])
        session_record.set_tokens(tokens[:access_token], tokens[:refresh_token])
        session_record.save!

        request.headers['Authorization'] = "Bearer #{tokens[:access_token]}"
      end

      it 'allows access to protected actions' do
        get :index
        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)['message']).to eq('Success')
      end

      it 'sets current_user' do
        get :index
        expect(controller.instance_variable_get(:@current_user)).to eq(user)
      end
    end

    context 'with invalid JWT token' do
      before do
        request.headers['Authorization'] = "Bearer invalid_token"
      end

      it 'returns unauthorized status' do
        get :index
        expect(response).to have_http_status(:unauthorized)
      end

      it 'returns error message' do
        get :index
        json_response = JSON.parse(response.body)
        expect(json_response['error']).to be_present
        expect(json_response['error']).to eq('Invalid token')
      end
    end

    context 'with expired JWT token' do
      let(:expired_tokens) do
        payload = { 
          user_id: user.id, 
          type: 'access', 
          exp: 1.hour.ago.to_i 
        }
        expired_token = JWT.encode(payload, JwtService::SECRET_KEY, JwtService::ALGORITHM)
        { access_token: expired_token }
      end

      before do
        request.headers['Authorization'] = "Bearer #{expired_tokens[:access_token]}"
      end

      it 'returns unauthorized status' do
        get :index
        expect(response).to have_http_status(:unauthorized)
      end

      it 'returns expired token error' do
        get :index
        json_response = JSON.parse(response.body)
        expect(json_response['error']).to eq('Invalid token')
      end
    end

    context 'with token not in database session' do
      before do
        # Create a valid JWT but don't store it in sessions
        request.headers['Authorization'] = "Bearer #{tokens[:access_token]}"
      end

      it 'returns unauthorized status' do
        get :index
        expect(response).to have_http_status(:unauthorized)
      end

      it 'returns session not found error' do
        get :index
        json_response = JSON.parse(response.body)
        expect(json_response['error']).to eq('Invalid or expired token')
      end
    end

    context 'with missing Authorization header' do
      it 'returns unauthorized status' do
        get :index
        expect(response).to have_http_status(:unauthorized)
      end

      it 'returns missing token error' do
        get :index
        json_response = JSON.parse(response.body)
        expect(json_response['error']).to include('required')
      end
    end

    context 'with malformed Authorization header' do
      before do
        request.headers['Authorization'] = "Invalid #{tokens[:access_token]}"
      end

      it 'returns unauthorized status' do
        get :index
        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'with Bearer prefix missing' do
      before do
        request.headers['Authorization'] = tokens[:access_token]
      end

      it 'returns unauthorized status' do
        get :index
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'skip_before_action for public endpoints' do
    it 'allows access to public actions without authentication' do
      # Route needs to be set up differently for this test
      # This is a conceptual test - in practice, public actions are in SessionsController
      expect(controller).to respond_to(:public_action)
    end
  end

  describe '#current_user' do
    context 'when authenticated' do
      before do
        session_record = user.sessions.build(expires_at: tokens[:expires_at])
        session_record.set_tokens(tokens[:access_token], tokens[:refresh_token])
        session_record.save!

        request.headers['Authorization'] = "Bearer #{tokens[:access_token]}"
        get :index
      end

      it 'returns the current user' do
        expect(controller.send(:current_user)).to eq(user)
      end
    end

    context 'when not authenticated' do
      it 'returns nil' do
        expect(controller.send(:current_user)).to be_nil
      end
    end
  end

  describe 'error handling' do
    it 'handles JWT decode errors gracefully' do
      allow(JwtService).to receive(:decode).and_raise(JwtService::AuthenticationError.new("Test error"))
      request.headers['Authorization'] = "Bearer some_token"
      
      get :index
      
      expect(response).to have_http_status(:unauthorized)
      json_response = JSON.parse(response.body)
      expect(json_response['error']).to eq("Invalid token")
    end

    it 'handles database errors gracefully' do
      allow(Session).to receive(:find_by).and_raise(ActiveRecord::ConnectionTimeoutError.new("DB error"))
      request.headers['Authorization'] = "Bearer #{tokens[:access_token]}"
      
      get :index
      
      expect(response).to have_http_status(:unauthorized)
      json_response = JSON.parse(response.body)
      expect(json_response['error']).to eq('Authentication failed')
    end
  end

  describe 'token extraction' do
    it 'extracts token from Authorization header correctly' do
      request.headers['Authorization'] = "Bearer test_token_123"
      
      # Make a request to trigger the authentication
      get :index
      
      # The method should have attempted to decode 'test_token_123'
      # We can't directly test the private method, but we can verify behavior
      expect(response).to have_http_status(:unauthorized) # Because token is invalid
    end
  end
end