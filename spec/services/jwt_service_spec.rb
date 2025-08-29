require 'rails_helper'

RSpec.describe JwtService do
  let(:user) { User.create!(name: "Test User", email: "test@example.com", password: "password") }

  describe '.generate_tokens' do
    it 'generates access and refresh tokens' do
      tokens = JwtService.generate_tokens(user)
      
      expect(tokens[:access_token]).to be_present
      expect(tokens[:refresh_token]).to be_present
      expect(tokens[:expires_at]).to be_a(Time)
      expect(tokens[:expires_at]).to be > Time.current
    end

    it 'generates tokens with correct payloads' do
      tokens = JwtService.generate_tokens(user)
      
      access_payload = JwtService.decode(tokens[:access_token])
      refresh_payload = JwtService.decode(tokens[:refresh_token])
      
      expect(access_payload[:user_id]).to eq(user.id)
      expect(access_payload[:type]).to eq('access')
      expect(refresh_payload[:user_id]).to eq(user.id)
      expect(refresh_payload[:type]).to eq('refresh')
    end
  end

  describe '.decode' do
    it 'decodes valid tokens' do
      tokens = JwtService.generate_tokens(user)
      payload = JwtService.decode(tokens[:access_token])
      
      expect(payload[:user_id]).to eq(user.id)
      expect(payload[:type]).to eq('access')
    end

    it 'raises error for invalid tokens' do
      expect {
        JwtService.decode('invalid_token')
      }.to raise_error(JwtService::AuthenticationError, /Invalid or expired token/)
    end

    it 'raises error for expired tokens' do
      # Create an expired token by manually setting exp in the past
      payload = { user_id: user.id, type: 'access', exp: 1.hour.ago.to_i }
      expired_token = JWT.encode(payload, JwtService::SECRET_KEY, JwtService::ALGORITHM)
      
      expect {
        JwtService.decode(expired_token)
      }.to raise_error(JwtService::AuthenticationError, /Invalid or expired token/)
    end
  end

  describe '.refresh_access_token' do
    let!(:tokens) { JwtService.generate_tokens(user) }
    let!(:session_record) do
      session = user.sessions.build(expires_at: tokens[:expires_at])
      session.set_tokens(tokens[:access_token], tokens[:refresh_token])
      session.save!
      session
    end

    it 'generates new access token with valid refresh token' do
      result = JwtService.refresh_access_token(tokens[:refresh_token])
      
      expect(result[:access_token]).to be_present
      expect(result[:access_token]).not_to eq(tokens[:access_token])
      expect(result[:expires_at]).to be > Time.current
      
      # Verify the new access token is valid
      payload = JwtService.decode(result[:access_token])
      expect(payload[:user_id]).to eq(user.id)
      expect(payload[:type]).to eq('access')
    end

    it 'updates session record with new access token hash' do
      old_token_hash = session_record.token_hash
      
      result = JwtService.refresh_access_token(tokens[:refresh_token])
      
      session_record.reload
      expect(session_record.token_hash).not_to eq(old_token_hash)
      expect(session_record.token_hash).to eq(Digest::SHA256.hexdigest(result[:access_token]))
    end

    it 'raises error for invalid refresh token' do
      expect {
        JwtService.refresh_access_token('invalid_refresh_token')
      }.to raise_error(JwtService::AuthenticationError)
    end

    it 'raises error when session is not found' do
      # Delete the session
      session_record.destroy
      
      expect {
        JwtService.refresh_access_token(tokens[:refresh_token])
      }.to raise_error(JwtService::AuthenticationError, /Session not found or expired/)
    end

    it 'raises error when refresh token is expired' do
      # Mark session as expired
      session_record.update!(expires_at: 1.hour.ago)
      
      expect {
        JwtService.refresh_access_token(tokens[:refresh_token])
      }.to raise_error(JwtService::AuthenticationError, /Session not found or expired/)
    end

    it 'raises error when token type is not refresh' do
      # Try to use access token as refresh token
      expect {
        JwtService.refresh_access_token(tokens[:access_token])
      }.to raise_error(JwtService::AuthenticationError, "Invalid token type")
    end
  end
end