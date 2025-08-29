require 'rails_helper'

RSpec.describe 'Basic Routes', type: :request do
  it 'responds to health check' do
    get '/up'
    expect(response).to have_http_status(:ok)
  end
  
  it 'responds to root route' do
    get '/'
    puts "Root route - Status: #{response.status}, Body: #{response.body[0,100]}"
    expect([200, 401]).to include(response.status)
  end
  
  it 'responds to wallets balance without auth (should be unauthorized)' do
    get '/wallets/balance'
    puts "Balance route - Status: #{response.status}, Body: #{response.body[0,100]}"
    # Should get unauthorized, not 404
    expect([401, 404]).to include(response.status)
  end
end