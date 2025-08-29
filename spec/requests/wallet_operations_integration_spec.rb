require 'rails_helper'

RSpec.describe 'Wallet Operations Integration', type: :request do
  let(:user1) { User.create!(name: "User 1", email: "user1@example.com", password: "password123") }
  let(:user2) { User.create!(name: "User 2", email: "user2@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Dev Team") }
  let(:stock) { Stock.create!(name: "AAPL Inc", symbol: "AAPL") }

  let(:user1_tokens) { JwtService.generate_tokens(user1) }
  let(:user2_tokens) { JwtService.generate_tokens(user2) }

  let(:user1_headers) do
    session1 = user1.sessions.build(expires_at: user1_tokens[:expires_at])
    session1.set_tokens(user1_tokens[:access_token], user1_tokens[:refresh_token])
    session1.save!
    
    {
      'Authorization' => "Bearer #{user1_tokens[:access_token]}",
      'Content-Type' => 'application/json'
    }
  end

  let(:user2_headers) do
    session2 = user2.sessions.build(expires_at: user2_tokens[:expires_at])
    session2.set_tokens(user2_tokens[:access_token], user2_tokens[:refresh_token])
    session2.save!
    session2.save!
    
    {
      'Authorization' => "Bearer #{user2_tokens[:access_token]}",
      'Content-Type' => 'application/json'
    }
  end

  describe 'Complete Wallet Flow' do
    context 'Deposit → Check Balance → Transfer → Withdraw' do
      it 'completes full wallet operations cycle' do
        # Step 1: Check initial balance
        get '/wallets/balance', headers: user1_headers
        
        expect(response).to have_http_status(:ok)
        balance_response = JSON.parse(response.body)
        expect(balance_response['balance'].to_f).to eq(0.0)

        # Step 2: Deposit funds
        post '/wallets/deposit', params: { amount: 1000.0 }.to_json, headers: user1_headers
        
        expect(response).to have_http_status(:ok)
        deposit_response = JSON.parse(response.body)
        expect(deposit_response['message']).to eq('Deposit successful')
        expect(deposit_response['transaction']['amount'].to_f).to eq(1000.0)
        expect(deposit_response['wallet']['balance'].to_f).to eq(1000.0)

        # Step 3: Check balance after deposit
        get '/wallets/balance', headers: user1_headers
        
        expect(response).to have_http_status(:ok)
        balance_response = JSON.parse(response.body)
        expect(balance_response['balance'].to_f).to eq(1000.0)

        # Step 4: Transfer to another user
        post '/wallets/transfer', params: { target_wallet_id: user2.wallet.id, amount: 300.0 }.to_json, headers: user1_headers
        
        expect(response).to have_http_status(:ok)
        transfer_response = JSON.parse(response.body)
        expect(transfer_response['message']).to eq('Transfer successful')
        expect(transfer_response['transaction']['amount'].to_f).to eq(300.0)
        expect(transfer_response['source_wallet']['balance'].to_f).to eq(700.0)

        # Step 5: Check user2 received the transfer
        get '/wallets/balance', headers: user2_headers
        
        expect(response).to have_http_status(:ok)
        user2_balance = JSON.parse(response.body)
        expect(user2_balance['balance'].to_f).to eq(300.0)

        # Step 6: Withdraw some funds
        post '/wallets/withdraw', params: { amount: 200.0 }.to_json, headers: user1_headers
        
        expect(response).to have_http_status(:ok)
        withdraw_response = JSON.parse(response.body)
        expect(withdraw_response['message']).to eq('Withdrawal successful')
        expect(withdraw_response['transaction']['amount'].to_f).to eq(200.0)
        expect(withdraw_response['wallet']['balance'].to_f).to eq(500.0)

        # Step 7: Final balance check
        get '/wallets/balance', headers: user1_headers
        
        expect(response).to have_http_status(:ok)
        final_balance = JSON.parse(response.body)
        expect(final_balance['balance'].to_f).to eq(500.0)

        # Step 8: Check transaction history
        get '/wallets/transactions', headers: user1_headers
        
        expect(response).to have_http_status(:ok)
        history_response = JSON.parse(response.body)
        expect(history_response['transactions'].length).to eq(3)
        
        # Should have deposit, transfer (outgoing), and withdraw
        transaction_types = history_response['transactions'].map { |t| t['type'] }
        expect(transaction_types).to contain_exactly('Deposit', 'Transfer', 'Withdraw')
      end
    end

    context 'Polymorphic wallet operations' do
      it 'handles operations across different wallet owner types' do
        # Deposit to user wallet
        post '/wallets/deposit', params: { amount: 500.0 }.to_json, headers: user1_headers
        expect(response).to have_http_status(:ok)

        # Transfer from user to team wallet
        post '/wallets/transfer', params: { target_wallet_id: team.wallet.id, amount: 200.0 }.to_json, headers: user1_headers
        
        expect(response).to have_http_status(:ok)
        
        # Verify team wallet received funds
        expect(team.wallet.reload.balance).to eq(200.0)

        # Transfer from user to stock wallet
        post '/wallets/transfer', params: { target_wallet_id: stock.wallet.id, amount: 100.0 }.to_json, headers: user1_headers
        
        expect(response).to have_http_status(:ok)
        
        # Verify stock wallet received funds
        expect(stock.wallet.reload.balance).to eq(100.0)

        # User should have 200 remaining (500 - 200 - 100)
        expect(user1.wallet.reload.balance).to eq(200.0)
      end
    end
  end

  describe 'Error Scenarios' do
    context 'Insufficient funds' do
      it 'prevents withdrawal when balance is insufficient' do
        post '/wallets/withdraw', params: { amount: 100.0 }.to_json, headers: user1_headers
        
        expect(response).to have_http_status(:unprocessable_entity)
        error_response = JSON.parse(response.body)
        expect(error_response['error']).to include('Insufficient balance')
      end

      it 'prevents transfer when balance is insufficient' do
        post '/wallets/transfer',
             params: { target_wallet_id: user2.wallet.id, amount: 100.0 }.to_json,
             headers: user1_headers
             
        expect(response).to have_http_status(:unprocessable_entity)
        error_response = JSON.parse(response.body)
        expect(error_response['error']).to include('Insufficient balance')
      end
    end

    context 'Invalid amounts' do
      it 'rejects negative deposit amounts' do
        post '/wallets/deposit', params: { amount: -100.0 }.to_json, headers: user1_headers
        
        expect(response).to have_http_status(:unprocessable_entity)
        error_response = JSON.parse(response.body)
        expect(error_response['error']).to include('positive number')
      end

      it 'rejects zero deposit amounts' do
        post '/wallets/deposit', params: { amount: 0.0 }.to_json, headers: user1_headers
        
        expect(response).to have_http_status(:unprocessable_entity)
        error_response = JSON.parse(response.body)
        expect(error_response['error']).to include('positive number')
      end

      it 'rejects negative withdrawal amounts' do
        # First add some funds
        post '/wallets/deposit', params: { amount: 500.0 }.to_json, headers: user1_headers
        
        post '/wallets/withdraw', params: { amount: -100.0 }.to_json, headers: user1_headers
        
        expect(response).to have_http_status(:unprocessable_entity)
        error_response = JSON.parse(response.body)
        expect(error_response['error']).to include('positive number')
      end

      it 'rejects negative transfer amounts' do
        post '/wallets/deposit', params: { amount: 500.0 }.to_json, headers: user1_headers
        
        post '/wallets/transfer', 
             params: { target_wallet_id: user2.wallet.id, amount: -100.0 }.to_json, 
             headers: user1_headers
        
        expect(response).to have_http_status(:unprocessable_entity)
        error_response = JSON.parse(response.body)
        expect(error_response['error']).to include('positive number')
      end
    end

    context 'Invalid target wallets' do
      it 'rejects transfer to non-existent wallet' do
        post '/wallets/deposit', params: { amount: 500.0 }.to_json, headers: user1_headers
        
        post '/wallets/transfer', 
             params: { target_wallet_id: 99999, amount: 100.0 }.to_json, 
             headers: user1_headers
        
        expect(response).to have_http_status(:unprocessable_entity)
        error_response = JSON.parse(response.body)
        expect(error_response['error']).to include('not found')
      end

      it 'rejects transfer to own wallet' do
        post '/wallets/deposit', params: { amount: 500.0 }.to_json, headers: user1_headers
        
        post '/wallets/transfer', 
             params: { target_wallet_id: user1.wallet.id, amount: 100.0 }.to_json, 
             headers: user1_headers
        
        expect(response).to have_http_status(:unprocessable_entity)
        error_response = JSON.parse(response.body)
        expect(error_response['error']).to include('Source and target wallet cannot be the same')
      end
    end

    context 'Missing parameters' do
      it 'rejects deposit without amount' do
        post '/wallets/deposit', params: {}.to_json, headers: user1_headers
        
        expect(response).to have_http_status(:unprocessable_entity)
        error_response = JSON.parse(response.body)
        expect(error_response['error']).to include('Amount must be a positive number')
      end

      it 'rejects transfer without target_wallet_id' do
        post '/wallets/transfer', params: { amount: 100.0 }.to_json, headers: user1_headers
        
        expect(response).to have_http_status(:unprocessable_entity)
        error_response = JSON.parse(response.body)
        expect(error_response['error']).to include('Target wallet not found')
      end

      it 'rejects transfer without amount' do
        post '/wallets/transfer', 
             params: { target_wallet_id: user2.wallet.id }.to_json, 
             headers: user1_headers
        
        expect(response).to have_http_status(:unprocessable_entity)
        error_response = JSON.parse(response.body)
        expect(error_response['error']).to include('Amount must be a positive number')
      end
    end
  end

  describe 'Concurrent Operations' do
    context 'Race condition prevention' do
      it 'handles concurrent transfers safely' do
        # Add initial funds
        post '/wallets/deposit', params: { amount: 1000.0 }.to_json, headers: user1_headers
        expect(response).to have_http_status(:ok)

        # Simulate concurrent transfers
        threads = []
        results = []
        threads = []

        10.times do |i|
          threads << Thread.new do
            # Each thread attempts to transfer 200
            # Only some should succeed due to insufficient funds
            post '/wallets/transfer', 
                 params: { target_wallet_id: user2.wallet.id, amount: 200.0 }.to_json, 
                 headers: user1_headers
            results << response.status
          end
        end

        threads.each(&:join)

        # Check results - some transfers should succeed, some may fail due to insufficient funds
        successful_transfers = results.count(200)
        failed_transfers = results.count(422) # Unprocessable Entity

        expect(successful_transfers).to be <= 5 # At most 5 transfers of 200 from 1000
        expect(successful_transfers + failed_transfers).to eq(results.length) # Should match results length
        
        # If balance allows all transfers (due to optimistic concurrency control), that's acceptable
        # The important thing is final balance consistency
        user1.wallet.reload
        expect(user1.wallet.balance).to be >= 0 # Never negative
        expected_balance = 1000 - (successful_transfers * 200)
        expect(user1.wallet.balance).to eq(expected_balance)
      end
    end
  end

  describe 'Transaction History' do
    before do
      post '/wallets/deposit', params: { amount: 1000.0 }.to_json, headers: user1_headers
      post '/wallets/transfer', 
           params: { target_wallet_id: user2.wallet.id, amount: 300.0 }.to_json, 
           headers: user1_headers
      post '/wallets/withdraw', params: { amount: 200.0 }.to_json, headers: user1_headers
    end

    it 'returns complete transaction history' do
      get '/wallets/transactions', headers: user1_headers
      
      expect(response).to have_http_status(:ok)
      history_response = JSON.parse(response.body)
      
      expect(history_response['transactions'].length).to eq(3) # deposit + transfer + withdraw
      
      # Check transaction details
      transactions = history_response['transactions']
      
      # Deposit
      deposit = transactions.find { |t| t['type'] == 'Deposit' }
      expect(deposit['amount'].to_f).to eq(1000.0)  # Convert to float if needed
      expect(deposit['source_wallet_id']).to be_nil
      expect(deposit['target_wallet_id']).to eq(user1.wallet.id)

      # Transfer
      transfer = transactions.find { |t| t['type'] == 'Transfer' }
      expect(transfer['amount'].to_f).to eq(300.0)  # Convert to float if needed
      expect(transfer['source_wallet_id']).to eq(user1.wallet.id)
      expect(transfer['target_wallet_id']).to eq(user2.wallet.id)

      # Withdraw
      withdraw = transactions.find { |t| t['type'] == 'Withdraw' }
      expect(withdraw['amount'].to_f).to eq(200.0)  # Convert to float if needed
      expect(withdraw['source_wallet_id']).to eq(user1.wallet.id)
      expect(withdraw['target_wallet_id']).to be_nil
    end

    it 'orders transactions by creation time (newest first)' do
      get '/wallets/transactions', headers: user1_headers
      
      expect(response).to have_http_status(:ok)
      history_response = JSON.parse(response.body)
      
      timestamps = history_response['transactions'].map { |t| t['created_at'] }
      expect(timestamps).to eq(timestamps.sort.reverse)
    end

    it 'includes wallet owner information in transactions' do
      get '/wallets/transactions', headers: user1_headers
      
      expect(response).to have_http_status(:ok)
      history_response = JSON.parse(response.body)
      
      # Find transfer transaction
      transfer = history_response['transactions'].find { |t| t['type'] == 'Transfer' }
      
      # Should include target wallet owner info
      expect(transfer).to have_key('target_wallet_owner')
      expect(transfer['target_wallet_owner']['type']).to eq('User')
      expect(transfer['target_wallet_owner']['name']).to eq(user2.name)
    end
  end

  describe 'Performance and Scaling' do
    it 'handles large transaction amounts with precision' do
      large_amount = 999999999.99
      
      post '/wallets/deposit', params: { amount: large_amount }.to_json, headers: user1_headers
      
      expect(response).to have_http_status(:ok)
      deposit_response = JSON.parse(response.body)
      expect(deposit_response['wallet']['balance'].to_f).to eq(large_amount)
    end

    it 'maintains decimal precision in calculations' do
      # Test with amounts that typically cause floating point errors
      post '/wallets/deposit', params: { amount: 0.1 }.to_json, headers: user1_headers
      post '/wallets/deposit', params: { amount: 0.2 }.to_json, headers: user1_headers
      
      get '/wallets/balance', headers: user1_headers
      
      expect(response).to have_http_status(:ok)
      balance_response = JSON.parse(response.body)
      expect(balance_response['balance']).to eq(0.3)
    end
  end

  describe 'Authorization' do
    it 'prevents users from accessing other users wallets directly' do
      # This test ensures wallet operations are scoped to current user
      # Try to get another user's balance (not possible with current API design)
      # But we can test that transfers require valid target wallets
      
      post '/wallets/deposit', params: { amount: 500.0 }.to_json, headers: user1_headers
      
      # Try to transfer to an invalid wallet ID (simulates trying to access restricted wallet)
      post '/wallets/transfer', 
           params: { target_wallet_id: 99999, amount: 100.0 }.to_json, 
           headers: user1_headers
      
      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'requires authentication for all wallet operations' do
      # Test without Authorization header
      post '/wallets/deposit', params: { amount: 100.0 }.to_json, 
           headers: { 'Content-Type' => 'application/json' }
      
      expect(response).to have_http_status(:unauthorized)

      get '/wallets/balance', 
          headers: { 'Content-Type' => 'application/json' }
      
      expect(response).to have_http_status(:unauthorized)

      get '/wallets/transactions', 
          headers: { 'Content-Type' => 'application/json' }
      
      expect(response).to have_http_status(:unauthorized)
    end
  end
end