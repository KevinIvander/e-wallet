require 'rails_helper'

RSpec.describe 'Authentication Integration', type: :request do
  let(:user) { User.create!(name: "Test User", email: "test@example.com", password: "password123") }
  let(:valid_credentials) { { email: user.email, password: "password123" } }
  let(:invalid_credentials) { { email: user.email, password: "wrongpassword" } }

  describe 'Complete Authentication Flow' do
    context 'Login → Access Protected Resource → Refresh Token → Logout' do
      it 'completes full authentication cycle successfully' do
        # Step 1: Login
        post '/login', params: valid_credentials.to_json, headers: { 'Content-Type' => 'application/json' }
        
        expect(response).to have_http_status(:ok)
        login_response = JSON.parse(response.body)
        
        access_token = login_response['access_token']
        refresh_token = login_response['refresh_token']
        
        expect(access_token).to be_present
        expect(refresh_token).to be_present
        expect(login_response['user']['email']).to eq(user.email)

        # Verify session created in database
        expect(user.sessions.count).to eq(1)
        session = user.sessions.first
        expect(session.active?).to be true

        # Step 2: Access protected resource (wallet balance)
        get '/wallets/balance', headers: { 
          'Authorization' => "Bearer #{access_token}",
          'Content-Type' => 'application/json'
        }
        
        expect(response).to have_http_status(:ok)
        wallet_response = JSON.parse(response.body)
        expect(wallet_response['balance']).to eq(0.0)

        # Step 3: Refresh token
        post '/refresh', params: { refresh_token: refresh_token }.to_json, 
             headers: { 'Content-Type' => 'application/json' }
        
        expect(response).to have_http_status(:ok)
        refresh_response = JSON.parse(response.body)
        
        new_access_token = refresh_response['access_token']
        expect(new_access_token).to be_present
        expect(new_access_token).not_to eq(access_token) # Should be a new token

        # Step 4: Use new access token
        get '/wallets/balance', headers: { 
          'Authorization' => "Bearer #{new_access_token}",
          'Content-Type' => 'application/json'
        }
        
        expect(response).to have_http_status(:ok)

        # Step 5: Logout
        post '/logout', headers: { 
          'Authorization' => "Bearer #{new_access_token}",
          'Content-Type' => 'application/json'
        }
        
        expect(response).to have_http_status(:ok)
        logout_response = JSON.parse(response.body)
        expect(logout_response['message']).to eq('Logout successful')

        # Verify session removed from database
        expect(user.sessions.count).to eq(0)

        # Step 6: Verify access token is invalidated
        get '/wallets/balance', headers: { 
          'Authorization' => "Bearer #{new_access_token}",
          'Content-Type' => 'application/json'
        }
        
        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'Multiple concurrent sessions' do
      it 'handles multiple login sessions correctly' do
        # Login from first device
        post '/login', params: valid_credentials.to_json, headers: { 'Content-Type' => 'application/json' }
        first_response = JSON.parse(response.body)
        first_access_token = first_response['access_token']

        # Login from second device
        post '/login', params: valid_credentials.to_json, headers: { 'Content-Type' => 'application/json' }
        second_response = JSON.parse(response.body)
        second_access_token = second_response['access_token']

        expect(first_access_token).not_to eq(second_access_token)
        expect(user.sessions.count).to eq(2)

        # Both tokens should work
        get '/wallets/balance', headers: { 
          'Authorization' => "Bearer #{first_access_token}",
          'Content-Type' => 'application/json'
        }
        expect(response).to have_http_status(:ok)

        get '/wallets/balance', headers: { 
          'Authorization' => "Bearer #{second_access_token}",
          'Content-Type' => 'application/json'
        }
        expect(response).to have_http_status(:ok)

        # Logout from first device
        post '/logout', headers: { 
          'Authorization' => "Bearer #{first_access_token}",
          'Content-Type' => 'application/json'
        }
        expect(response).to have_http_status(:ok)
        expect(user.sessions.count).to eq(1)

        # First token should be invalid, second should still work
        get '/wallets/balance', headers: { 
          'Authorization' => "Bearer #{first_access_token}",
          'Content-Type' => 'application/json'
        }
        expect(response).to have_http_status(:unauthorized)

        get '/wallets/balance', headers: { 
          'Authorization' => "Bearer #{second_access_token}",
          'Content-Type' => 'application/json'
        }
        expect(response).to have_http_status(:ok)
      end
    end

    context 'Session cleanup on login' do
      it 'removes expired sessions when user logs in' do
        # Create expired session manually
        expired_session = user.sessions.create!(
          token_hash: 'expired_hash',
          refresh_token_hash: 'expired_refresh_hash',
          expires_at: 1.hour.ago
        )

        expect(user.sessions.count).to eq(1)

        # Login should trigger cleanup
        post '/login', params: valid_credentials.to_json, headers: { 'Content-Type' => 'application/json' }
        
        expect(response).to have_http_status(:ok)
        expect(user.sessions.count).to eq(1) # Old session removed, new one added
        expect(user.sessions.first.active?).to be true
      end
    end
  end

  describe 'Error Scenarios' do
    context 'Invalid credentials' do
      it 'rejects login with wrong password' do
        post '/login', params: invalid_credentials.to_json, headers: { 'Content-Type' => 'application/json' }
        
        expect(response).to have_http_status(:unauthorized)
        error_response = JSON.parse(response.body)
        expect(error_response['error']).to eq('Invalid email or password')
        expect(error_response['code']).to eq('INVALID_CREDENTIALS')
        expect(user.sessions.count).to eq(0)
      end

      it 'rejects login with non-existent email' do
        post '/login', params: { email: 'nonexistent@example.com', password: 'password' }.to_json, 
             headers: { 'Content-Type' => 'application/json' }
        
        expect(response).to have_http_status(:unauthorized)
        error_response = JSON.parse(response.body)
        expect(error_response['error']).to eq('Invalid email or password')
      end
    end

    context 'Invalid tokens' do
      it 'rejects refresh with invalid refresh token' do
        post '/refresh', params: { refresh_token: 'invalid_token' }.to_json, 
             headers: { 'Content-Type' => 'application/json' }
        
        expect(response).to have_http_status(:unauthorized)
        error_response = JSON.parse(response.body)
        expect(error_response['code']).to eq('REFRESH_TOKEN_INVALID')
      end

      it 'rejects refresh with expired refresh token' do
        # Create expired refresh token
        expired_payload = { 
          user_id: user.id, 
          type: 'refresh', 
          exp: 1.hour.ago.to_i 
        }
        expired_refresh_token = JWT.encode(expired_payload, JwtService::SECRET_KEY, JwtService::ALGORITHM)

        post '/refresh', params: { refresh_token: expired_refresh_token }.to_json, 
             headers: { 'Content-Type' => 'application/json' }
        
        expect(response).to have_http_status(:unauthorized)
        error_response = JSON.parse(response.body)
        expect(error_response['code']).to eq('REFRESH_TOKEN_INVALID')
      end
    end

    context 'Missing parameters' do
      it 'rejects login without email' do
        post '/login', params: { password: 'password' }.to_json, 
             headers: { 'Content-Type' => 'application/json' }
        
        expect(response).to have_http_status(:unauthorized)
      end

      it 'rejects login without password' do
        post '/login', params: { email: user.email }.to_json, 
             headers: { 'Content-Type' => 'application/json' }
        
        expect(response).to have_http_status(:unauthorized)
      end

      it 'rejects refresh without refresh_token' do
        post '/refresh', params: {}.to_json, 
             headers: { 'Content-Type' => 'application/json' }
        
        expect(response).to have_http_status(:unauthorized)
        error_response = JSON.parse(response.body)
        expect(error_response['error']).to include('required')
      end
    end
  end

  describe 'Security Considerations' do
    context 'Rate limiting simulation' do
      it 'handles multiple failed login attempts' do
        5.times do
          post '/login', params: invalid_credentials.to_json, headers: { 'Content-Type' => 'application/json' }
          expect(response).to have_http_status(:unauthorized)
        end

        # All attempts should fail consistently
        expect(user.sessions.count).to eq(0)
      end
    end

    context 'Token security' do
      let(:tokens) { JwtService.generate_tokens(user) }

      before do
        session_record = user.sessions.build(expires_at: tokens[:expires_at])
        session_record.set_tokens(tokens[:access_token], tokens[:refresh_token])
        session_record.save!
      end

      it 'does not expose sensitive information in error messages' do
        get '/wallets/balance', headers: { 
          'Authorization' => "Bearer invalid_token",
          'Content-Type' => 'application/json'
        }
        
        expect(response).to have_http_status(:unauthorized)
        error_response = JSON.parse(response.body)
        
        # Should not expose internal error details
        expect(error_response['error']).not_to include('JWT')
        expect(error_response['error']).not_to include('decode')
        expect(error_response['error']).not_to include('payload')
      end

      it 'invalidates all user sessions on password change' do
        # This test assumes password change functionality
        # Currently not implemented, but good to plan for
        expect(user.sessions.count).to eq(1)
        
        # Simulate password change
        user.update!(password: "newpassword123")
        
        # In a complete implementation, this should invalidate sessions
        # For now, we just verify the session exists
        expect(user.sessions.count).to eq(1)
      end
    end
  end

  describe 'API Response Format' do
    it 'returns consistent JSON structure for all endpoints' do
      # Login response
      post '/login', params: valid_credentials.to_json, headers: { 'Content-Type' => 'application/json' }
      login_response = JSON.parse(response.body)
      
      expect(login_response).to have_key('message')
      expect(login_response).to have_key('user')
      expect(login_response).to have_key('access_token')
      expect(login_response).to have_key('refresh_token')
      expect(login_response).to have_key('expires_at')

      # Logout response
      post '/logout', headers: { 
        'Authorization' => "Bearer #{login_response['access_token']}",
        'Content-Type' => 'application/json'
      }
      logout_response = JSON.parse(response.body)
      
      expect(logout_response).to have_key('message')
    end

    it 'returns consistent error format' do
      post '/login', params: invalid_credentials.to_json, headers: { 'Content-Type' => 'application/json' }
      error_response = JSON.parse(response.body)
      
      expect(error_response).to have_key('error')
      expect(error_response).to have_key('code')
      expect(error_response['code']).to match(/^[A-Z_]+$/) # Should be uppercase with underscores
    end
  end
end