require 'rails_helper'

RSpec.describe SessionsController, type: :controller do
  let(:user) { User.create!(name: "Test User", email: "test@example.com", password: "password123") }
  let(:valid_params) { { email: user.email, password: "password123" } }
  let(:invalid_params) { { email: user.email, password: "wrongpassword" } }
  
  before do
    request.headers['Content-Type'] = 'application/json'
  end

  describe 'POST #create' do
    context 'with valid credentials' do
      it 'successfully logs in and returns JWT tokens' do
        post :create, params: valid_params, as: :json
        
        expect(response).to have_http_status(:ok)
        
        json_response = JSON.parse(response.body)
        expect(json_response['message']).to eq('Login successful')
        expect(json_response['access_token']).to be_present
        expect(json_response['refresh_token']).to be_present
        expect(json_response['user']['email']).to eq(user.email)
        expect(json_response['expires_at']).to be_present
        
        # Check session created in database
        expect(user.sessions.count).to eq(1)
        session = user.sessions.first
        expect(session.active?).to be true
      end
      
      it 'cleans up expired sessions on login' do
        # Create expired session
        expired_session = user.sessions.create!(
          token_hash: 'expired_hash',
          refresh_token_hash: 'expired_refresh_hash',
          expires_at: 1.hour.ago
        )
        
        expect(user.sessions.count).to eq(1)
        
        post :create, params: valid_params, as: :json
        
        expect(response).to have_http_status(:ok)
        expect(user.sessions.count).to eq(1) # Old expired session removed
        expect(user.sessions.first.active?).to be true
      end
    end
    
    context 'with invalid credentials' do
      it 'returns unauthorized with error message' do
        post :create, params: invalid_params, as: :json
        
        expect(response).to have_http_status(:unauthorized)
        
        json_response = JSON.parse(response.body)
        expect(json_response['error']).to eq('Invalid email or password')
        expect(json_response['code']).to eq('INVALID_CREDENTIALS')
      end
    end
    
    context 'with missing parameters' do
      it 'returns error when email is missing' do
        post :create, params: { password: 'password' }, as: :json
        
        expect(response).to have_http_status(:unauthorized)
      end
      
      it 'returns error when password is missing' do
        post :create, params: { email: user.email }, as: :json
        
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'POST #refresh' do
    let(:tokens) { JwtService.generate_tokens(user) }
    let!(:session) do
      session_record = user.sessions.build(expires_at: tokens[:expires_at])
      session_record.set_tokens(tokens[:access_token], tokens[:refresh_token])
      session_record.save!
      session_record
    end
    
    context 'with valid refresh token' do
      it 'successfully refreshes access token' do
        post :refresh, params: { refresh_token: tokens[:refresh_token] }, as: :json
        
        expect(response).to have_http_status(:ok)
        
        json_response = JSON.parse(response.body)
        expect(json_response['access_token']).to be_present
        expect(json_response['access_token']).not_to eq(tokens[:access_token])
        expect(json_response['message']).to eq('Token refreshed successfully')
      end
    end
    
    context 'with invalid refresh token' do
      it 'returns error for invalid refresh token' do
        post :refresh, params: { refresh_token: 'invalid_token' }, as: :json
        
        expect(response).to have_http_status(:unauthorized)
        
        json_response = JSON.parse(response.body)
        expect(json_response['code']).to eq('REFRESH_TOKEN_INVALID')
      end
    end
    
    context 'with missing refresh token' do
      it 'returns error when refresh token is missing' do
        post :refresh, params: {}, as: :json
        
        expect(response).to have_http_status(:unauthorized)
        
        json_response = JSON.parse(response.body)
        expect(json_response['error']).to include('Refresh token is required')
      end
    end
  end

  describe 'DELETE #destroy' do
    let(:tokens) { JwtService.generate_tokens(user) }
    let!(:session) do
      session_record = user.sessions.build(expires_at: tokens[:expires_at])
      session_record.set_tokens(tokens[:access_token], tokens[:refresh_token])
      session_record.save!
      session_record
    end
    
    context 'with valid authorization' do
      before do
        request.headers['Authorization'] = "Bearer #{tokens[:access_token]}"
      end
      
      it 'successfully logs out and deletes session' do
        expect(user.sessions.count).to eq(1)
        
        delete :destroy
        
        expect(response).to have_http_status(:ok)
        
        json_response = JSON.parse(response.body)
        expect(json_response['message']).to eq('Logout successful')
        
        expect(user.sessions.count).to eq(0)
      end
    end
    
    context 'when no authorization header is present' do
      it 'handles logout when no authorization header is present' do
        delete :destroy
        
        expect(response).to have_http_status(:bad_request)
        
        json_response = JSON.parse(response.body)
        expect(json_response['error']).to be_present
      end
    end
  end
end