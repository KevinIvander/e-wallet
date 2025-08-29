require 'rails_helper'

RSpec.describe "Debug Routes", type: :request do
  describe "GET /wallets/balance" do
    it "hits the wallets controller" do
      # Make request without authentication to see if it reaches controller
      get '/wallets/balance'
      
      puts "Response status: #{response.status}"
      puts "Response body: #{response.body}"
      puts "Response headers: #{response.headers}"
      
      # Should get 401 unauthorized, not 404 not found
      expect(response.status).not_to eq(404)
    end
    
    it "hits the route with authentication" do
      # Create user and login
      user = User.create!(
        name: "Test User", 
        email: "test@example.com", 
        password: "password123"
      )
      
      post '/login', params: { email: "test@example.com", password: "password123" }.to_json,
           headers: { 'Content-Type' => 'application/json' }
      
      login_response = JSON.parse(response.body)
      access_token = login_response['access_token']
      
      # Make authenticated request
      get '/wallets/balance', headers: { 
        'Authorization' => "Bearer #{access_token}",
        'Content-Type' => 'application/json'
      }
      
      puts "Authenticated response status: #{response.status}"
      puts "Authenticated response body: #{response.body}"
      puts "Authenticated response headers: #{response.headers}"
      
      expect(response.status).to eq(200)
    end
  end
end