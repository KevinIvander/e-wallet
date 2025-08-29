class JwtService
  SECRET_KEY = ENV['JWT_SECRET_KEY'] || Rails.application.credentials.secret_key_base || 'your-secret-key'
  ALGORITHM = 'HS256'
  ACCESS_TOKEN_EXPIRY = 1.hour
  REFRESH_TOKEN_EXPIRY = 30.days

  def self.encode_access_token(payload)
    payload[:exp] = ACCESS_TOKEN_EXPIRY.from_now.to_i
    payload[:type] = 'access'
    JWT.encode(payload, SECRET_KEY, ALGORITHM)
  end

  def self.encode_refresh_token(payload)
    payload[:exp] = REFRESH_TOKEN_EXPIRY.from_now.to_i
    payload[:type] = 'refresh'
    JWT.encode(payload, SECRET_KEY, ALGORITHM)
  end

  def self.decode(token)
    decoded = JWT.decode(token, SECRET_KEY, true, { algorithm: ALGORITHM })
    decoded[0].with_indifferent_access
  rescue JWT::DecodeError, JWT::ExpiredSignature => e
    raise AuthenticationError, "Invalid or expired token: #{e.message}"
  end

  def self.generate_tokens(user)
    payload = { 
      user_id: user.id,
      iat: Time.current.to_i,
      nonce: SecureRandom.hex(8)
    }
    
    access_token = encode_access_token(payload.dup)
    refresh_token = encode_refresh_token(payload.dup)

    {
      access_token: access_token,
      refresh_token: refresh_token,
      expires_at: ACCESS_TOKEN_EXPIRY.from_now
    }
  end

  def self.refresh_access_token(refresh_token)
    payload = decode(refresh_token)
    
    raise AuthenticationError, "Invalid token type" unless payload[:type] == 'refresh'
    
    user = User.find(payload[:user_id])
    session = Session.find_by_refresh_token(refresh_token)
    
    raise AuthenticationError, "Session not found or expired" unless session&.active?
    
    # Generate new access token with unique timestamp and nonce
    new_payload = { 
      user_id: user.id,
      iat: Time.current.to_i,
      nonce: SecureRandom.hex(8)
    }
    new_access_token = encode_access_token(new_payload)
    
    # Update session with new access token hash
    session.update!(
      token_hash: Digest::SHA256.hexdigest(new_access_token),
      expires_at: ACCESS_TOKEN_EXPIRY.from_now
    )

    {
      access_token: new_access_token,
      expires_at: ACCESS_TOKEN_EXPIRY.from_now
    }
  end

  class AuthenticationError < StandardError; end
end