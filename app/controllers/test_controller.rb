class TestController < ApplicationController
  # No authentication needed for test routes
  
  def index
    render json: { message: 'Test successful' }
  end
end