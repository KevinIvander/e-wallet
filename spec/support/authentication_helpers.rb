module AuthenticationHelpers
  # Helper method to create a user and generate authentication headers
  def create_authenticated_user(user_attributes = {})
    default_attributes = {
      name: "Test User",
      email: "test@example.com",
      password: "password123"
    }
    
    user = User.create!(default_attributes.merge(user_attributes))
    tokens = JwtService.generate_tokens(user)
    
    # Create session in database with proper token hashes
    session_record = user.sessions.build(expires_at: tokens[:expires_at])
    session_record.set_tokens(tokens[:access_token], tokens[:refresh_token])
    session_record.save!
    
    {
      user: user,
      tokens: tokens,
      headers: {
        'Authorization' => "Bearer #{tokens[:access_token]}",
        'Content-Type' => 'application/json'
      }
    }
  end

  # Helper method to create multiple authenticated users
  def create_authenticated_users(count = 2)
    users = []
    count.times do |i|
      auth_data = create_authenticated_user(
        name: "User #{i + 1}",
        email: "user#{i + 1}@example.com"
      )
      users << auth_data
    end
    users
  end

  # Helper method to create expired token
  def create_expired_token(user)
    payload = { 
      user_id: user.id, 
      type: 'access', 
      exp: 1.hour.ago.to_i 
    }
    JWT.encode(payload, JwtService::SECRET_KEY, JwtService::ALGORITHM)
  end

  # Helper method to create invalid session scenario
  def create_token_without_session(user)
    tokens = JwtService.generate_tokens(user)
    # Don't create session in database
    {
      access_token: tokens[:access_token],
      refresh_token: tokens[:refresh_token]
    }
  end

  # Helper method to authenticate request
  def authenticate_request_with(auth_data)
    request.headers.merge!(auth_data[:headers])
  end

  # Helper method to make authenticated API calls
  def authenticated_post(path, params = {}, auth_data = nil)
    auth_data ||= create_authenticated_user
    post path, params: params.to_json, headers: auth_data[:headers]
    JSON.parse(response.body) if response.content_type.include?('application/json')
  end

  def authenticated_get(path, params = {}, auth_data = nil)
    auth_data ||= create_authenticated_user  
    get path, params: params, headers: auth_data[:headers]
    JSON.parse(response.body) if response.content_type.include?('application/json')
  end

  def authenticated_put(path, params = {}, auth_data = nil)
    auth_data ||= create_authenticated_user
    put path, params: params.to_json, headers: auth_data[:headers]
    JSON.parse(response.body) if response.content_type.include?('application/json')
  end

  def authenticated_delete(path, params = {}, auth_data = nil)
    auth_data ||= create_authenticated_user
    delete path, params: params, headers: auth_data[:headers]
    JSON.parse(response.body) if response.content_type.include?('application/json')
  end
end