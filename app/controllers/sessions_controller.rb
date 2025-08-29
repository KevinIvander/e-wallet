class SessionsController < ApplicationController
  # No authentication needed for session management

  def create
    user = User.find_by(email: params[:email])
    
    if user&.authenticate(params[:password])
      # Generate JWT tokens
      tokens = JwtService.generate_tokens(user)
      
      # Create session record in database
      session_record = user.sessions.build(expires_at: tokens[:expires_at])
      session_record.set_tokens(tokens[:access_token], tokens[:refresh_token])
      session_record.save!
      
      # Cleanup expired sessions for this user
      user.cleanup_expired_sessions
      
      render json: {
        message: 'Login successful',
        user: {
          id: user.id,
          name: user.name,
          email: user.email
        },
        access_token: tokens[:access_token],
        refresh_token: tokens[:refresh_token],
        expires_at: tokens[:expires_at].iso8601
      }, status: :ok
    else
      render json: { 
        error: 'Invalid email or password',
        code: 'INVALID_CREDENTIALS'
      }, status: :unauthorized
    end
  end

  def refresh
    refresh_token = params[:refresh_token]
    
    return render_unauthorized("Refresh token is required") unless refresh_token.present?

    begin
      result = JwtService.refresh_access_token(refresh_token)
      
      render json: {
        message: 'Token refreshed successfully',
        access_token: result[:access_token],
        expires_at: result[:expires_at].iso8601
      }, status: :ok
    rescue JwtService::AuthenticationError => e
      render json: {
        error: e.message,
        code: 'REFRESH_TOKEN_INVALID'
      }, status: :unauthorized
    end
  end

  def destroy
    token = extract_token_from_header
    
    if token.present?
      begin
        # Find and delete the session
        session_record = Session.find_by_token(token)
        session_record&.destroy
        
        render json: { 
          message: 'Logout successful' 
        }, status: :ok
      rescue => e
        render json: { 
          message: 'Logout completed', 
          note: 'Session may have already been cleared'
        }, status: :ok
      end
    else
      render json: { 
        error: 'No active session found',
        code: 'NO_SESSION'
      }, status: :bad_request
    end
  end

  private

  def session_params
    params.permit(:email, :password, :refresh_token)
  end

  def extract_token_from_header
    auth_header = request.headers['Authorization']
    return nil unless auth_header.present?
    
    # Extract token from "Bearer <token>" format
    token = auth_header.split(' ').last
    token.presence
  end

  def render_unauthorized(message = "Unauthorized")
    render json: { 
      error: message,
      code: 'UNAUTHORIZED'
    }, status: :unauthorized
  end
end