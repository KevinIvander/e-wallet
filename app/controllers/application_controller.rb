class ApplicationController < ActionController::Base
  # Skip CSRF for API endpoints
  protect_from_forgery with: :null_session
  
  # Allow both JSON and form data
  skip_before_action :verify_authenticity_token
  
  # No global authentication - controllers will handle individually
  
  protected
  
  def current_user
    @current_user
  end
  
  def authenticate_user!
    authorization_header = request.headers['Authorization']
    
    unless authorization_header&.start_with?('Bearer ')
      render json: { error: 'Token required' }, status: :unauthorized
      return
    end

    token = authorization_header.split(' ')[1]
    
    unless token
      render json: { error: 'Invalid token format' }, status: :unauthorized
      return
    end

    begin
      decoded_payload = JwtService.decode(token)
      user_id = decoded_payload[:user_id]
      
      session = Session.find_by(token_hash: Digest::SHA256.hexdigest(token))
      
      unless session && session.expires_at > Time.current
        render json: { error: 'Invalid or expired token' }, status: :unauthorized
        return
      end

      @current_user = session.user
    rescue JwtService::AuthenticationError => e
      render json: { error: 'Invalid token' }, status: :unauthorized
    rescue ActiveRecord::RecordNotFound => e
      Rails.logger.debug "User not found: #{e.message}"
      render json: { error: 'User not found' }, status: :unauthorized
    rescue => e
      Rails.logger.debug "Unexpected error in authentication: #{e.message}"
      Rails.logger.debug "Error backtrace: #{e.backtrace.first(5).join(', ')}"
      render json: { error: 'Authentication failed' }, status: :unauthorized
    end
  end
  
  private
  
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
