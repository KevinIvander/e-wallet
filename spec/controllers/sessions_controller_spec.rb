require 'rails_helper'

RSpec.describe SessionsController, type: :controller do
  let(:user) { User.create!(name: "Test User", email: "test@example.com", password: "password") }

  describe 'POST #create' do
    it 'successfully logs in with valid credentials and returns JWT tokens' do
      post :create, params: { email: user.email, password: 'password' }
      
      expect(response).to have_http_status(:ok)
      
      json_response = JSON.parse(response.body)
      expect(json_response['message']).to eq('Login successful')
      expect(json_response['user']['email']).to eq(user.email)
      expect(json_response['access_token']).to be_present
      expect(json_response['refresh_token']).to be_present
      expect(json_response['expires_at']).to be_present
      
      # Verify session is created in database
      expect(user.sessions.count).to eq(1)
      session = user.sessions.first
      expect(session.active?).to be true
    end

    it 'returns error for invalid credentials' do
      post :create, params: { email: user.email, password: 'wrongpassword' }
      
      expect(response).to have_http_status(:unauthorized)
      
      json_response = JSON.parse(response.body)
      expect(json_response['error']).to eq('Invalid email or password')
      expect(json_response['code']).to eq('INVALID_CREDENTIALS')
      
      expect(user.sessions.count).to eq(0)
    end

    it 'returns error for non-existent user' do
      post :create, params: { email: 'nonexistent@example.com', password: 'password' }
      
      expect(response).to have_http_status(:unauthorized)
      
      json_response = JSON.parse(response.body)
      expect(json_response['error']).to eq('Invalid email or password')
    end
  end

  describe 'POST #refresh' do
    let!(:tokens) { JwtService.generate_tokens(user) }
    let!(:session_record) do
      session = user.sessions.build(expires_at: tokens[:expires_at])
      session.set_tokens(tokens[:access_token], tokens[:refresh_token])
      session.save!
      session
    end

    it 'successfully refreshes access token with valid refresh token' do
      post :refresh, params: { refresh_token: tokens[:refresh_token] }
      
      expect(response).to have_http_status(:ok)
      
      json_response = JSON.parse(response.body)
      expect(json_response['message']).to eq('Token refreshed successfully')
      expect(json_response['access_token']).to be_present
      expect(json_response['access_token']).not_to eq(tokens[:access_token])
      expect(json_response['expires_at']).to be_present
    end

    it 'returns error for invalid refresh token' do
      post :refresh, params: { refresh_token: 'invalid_token' }
      
      expect(response).to have_http_status(:unauthorized)
      
      json_response = JSON.parse(response.body)
      expect(json_response['code']).to eq('REFRESH_TOKEN_INVALID')
    end

    it 'returns error when refresh token is missing' do
      post :refresh, params: {}
      
      expect(response).to have_http_status(:unauthorized)
      
      json_response = JSON.parse(response.body)
      expect(json_response['error']).to eq('Refresh token is required')
    end
  end

  describe 'DELETE #destroy' do
    let!(:tokens) { JwtService.generate_tokens(user) }
    let!(:expired_session) do
      session = user.sessions.build(expires_at: tokens[:expires_at])
      session.set_tokens(tokens[:access_token], tokens[:refresh_token])
      session.save!
      session
    end

    it 'successfully logs out and deletes session' do
      request.headers['Authorization'] = "Bearer #{tokens[:access_token]}"
      
      expect {
        delete :destroy
      }.to change { Session.count }.by(-1)
      
      expect(response).to have_http_status(:ok)
      
      json_response = JSON.parse(response.body)
      expect(json_response['message']).to eq('Logout successful')
    end

    it 'handles logout when no authorization header is present' do
      delete :destroy
      
      expect(response).to have_http_status(:bad_request)
      
      json_response = JSON.parse(response.body)
      expect(json_response['code']).to eq('NO_SESSION')
    end
  end
end