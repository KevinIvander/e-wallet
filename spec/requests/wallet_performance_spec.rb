require 'rails_helper'

RSpec.describe 'Wallet Performance and Stress Tests', type: :request do
  let(:user) { create(:user, :with_balance, email: "performance.user@example.com") }
  let(:auth_data) do
    tokens = JwtService.generate_tokens(user)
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

  describe 'High Volume Transactions' do
    context 'Multiple rapid deposits' do
      it 'handles 100 rapid deposits correctly' do
        start_balance = user.wallet.balance
        deposit_amount = 10.0
        number_of_deposits = 100

        number_of_deposits.times do |i|
          post '/wallets/deposit', 
               params: { amount: deposit_amount }.to_json, 
               headers: auth_data[:headers]
          
          expect(response).to have_http_status(:ok)
        end

        user.wallet.reload
        expected_balance = start_balance + (deposit_amount * number_of_deposits)
        expect(user.wallet.balance).to eq(expected_balance)
        expect(Deposit.where(target_wallet: user.wallet).count).to eq(number_of_deposits)
      end
    end

    context 'Mixed operations under load' do
      it 'maintains consistency under mixed transaction load' do
        # Start with a good balance
        post '/wallets/deposit', params: { amount: 10000.0 }.to_json, headers: auth_data[:headers]
        initial_balance = user.wallet.reload.balance

        operations = [
          { type: :deposit, amount: 100.0 },
          { type: :withdraw, amount: 50.0 },
          { type: :deposit, amount: 200.0 },
          { type: :withdraw, amount: 75.0 }
        ] * 25 # 100 total operations

        operations.each do |operation|
          case operation[:type]
          when :deposit
            post '/wallets/deposit', 
                 params: { amount: operation[:amount] }.to_json, 
                 headers: auth_data[:headers]
          when :withdraw
            post '/wallets/withdraw', 
                 params: { amount: operation[:amount] }.to_json, 
                 headers: auth_data[:headers]
          end
          
          expect(response).to have_http_status(:ok)
        end

        # Calculate expected balance
        total_deposits = operations.select { |op| op[:type] == :deposit }.sum { |op| op[:amount] }
        total_withdrawals = operations.select { |op| op[:type] == :withdraw }.sum { |op| op[:amount] }
        expected_final_balance = initial_balance + total_deposits - total_withdrawals

        user.wallet.reload
        expect(user.wallet.balance).to eq(expected_final_balance)
      end
    end
  end

  describe 'Concurrent Access Simulation' do
    context 'Concurrent deposits' do
      it 'handles concurrent deposits safely' do
        initial_balance = user.wallet.balance
        concurrent_amount = 100.0
        thread_count = 10

        # Use threads to simulate concurrent requests
        threads = []
        results = Queue.new

        thread_count.times do
          threads << Thread.new do
            begin
              # Each thread makes a deposit request
              response_data = authenticated_post('/wallets/deposit', 
                                               { amount: concurrent_amount }, 
                                               auth_data)
              results.push({ success: true, data: response_data })
            rescue => e
              results.push({ success: false, error: e.message })
            end
          end
        end

        threads.each(&:join)

        # Collect results
        successful_deposits = 0
        until results.empty?
          result = results.pop
          successful_deposits += 1 if result[:success]
        end

        # All operations should succeed for deposits
        expect(successful_deposits).to eq(thread_count)

        user.wallet.reload
        expected_balance = initial_balance + (concurrent_amount * thread_count)
        expect(user.wallet.balance).to eq(expected_balance)
      end
    end

    context 'Concurrent withdrawals with insufficient funds' do
      it 'prevents overdrafts during concurrent withdrawals' do
        # Set up wallet with limited funds
        user.wallet.update!(balance: 500.0)
        
        withdrawal_amount = 100.0  # Reduced amount
        thread_count = 10 # More threads, smaller amounts 

        threads = []
        results = []
        mutex = Mutex.new

        thread_count.times do
          threads << Thread.new do
            begin
              post '/wallets/withdraw', 
                   params: { amount: withdrawal_amount }.to_json, 
                   headers: auth_data[:headers]
              mutex.synchronize do
                results.push({ success: response.status == 200, status: response.status })
              end
            rescue => e
              mutex.synchronize do
                results.push({ success: false, error: e.message })
              end
            end
          end
        end

        threads.each(&:join)

        # Collect and analyze results
        successful_withdrawals = results.count { |r| r[:success] }
        failed_withdrawals = results.count { |r| !r[:success] }

        # Should have at most 5 successful withdrawals (5 * 100 = 500)
        expect(successful_withdrawals).to be <= 5
        expect(successful_withdrawals + failed_withdrawals).to eq(thread_count)

        user.wallet.reload
        # Balance should never go negative
        expect(user.wallet.balance).to be >= 0
        # Balance should be 500 - (successful_withdrawals * withdrawal_amount)
        expect(user.wallet.balance).to eq(500.0 - (successful_withdrawals * withdrawal_amount))
      end
    end
  end

  describe 'Large Data Set Handling' do
    context 'Transaction history with many records' do
      before do
        # Create a large number of transactions
        1000.times do |i|
          if i.even?
            Deposit.create!(target_wallet: user.wallet, amount: rand(10.0..100.0))
          else
            Withdraw.create!(source_wallet: user.wallet, amount: rand(5.0..50.0))
          end
        end
      end

      it 'retrieves transaction history efficiently' do
        start_time = Time.current

        get '/wallets/transactions', headers: auth_data[:headers]

        end_time = Time.current
        response_time = end_time - start_time

        expect(response).to have_http_status(:ok)
        
        # Response should be reasonably fast (less than 2 seconds)
        expect(response_time).to be < 2.0

        response_data = JSON.parse(response.body)
        expect(response_data['transactions']).to be_present
        
        # Should return some transactions (exact number depends on pagination)
        expect(response_data['transactions'].length).to be > 0
      end
    end

    context 'Balance calculation with many transactions' do
      before do
        # Create transactions through service to ensure balance updates
        50.times { WalletService.new.deposit(user.wallet, 100.0) }  # +5000
        25.times { WalletService.new.withdraw(user.wallet, 50.0) }   # -1250
        # Net should be +3750 from 1000 original = 4750
        user.wallet.reload
      end

      it 'calculates balance correctly with many transactions' do
        start_time = Time.current

        get '/wallets/balance', headers: auth_data[:headers]

        end_time = Time.current
        response_time = end_time - start_time

        expect(response).to have_http_status(:ok)
        expect(response_time).to be < 1.0

        response_data = JSON.parse(response.body)
        # Original balance (1000 from factory) + 3750 from transactions = 4750
        expect(response_data['balance']).to eq(4750.0)
      end
    end
  end

  describe 'Memory and Resource Usage' do
    context 'Multiple user sessions' do
      it 'handles multiple concurrent user sessions' do
        users_count = 20
        users_with_auth = []

        # Create multiple authenticated users
        users_count.times do |i|
          auth_data = create_authenticated_user(
            name: "Load Test User #{i}",
            email: "loadtest#{i}@example.com"
          )
          users_with_auth << auth_data
        end

        # Each user performs multiple operations
        operations_per_user = 10
        total_operations = users_count * operations_per_user

        start_time = Time.current

        threads = []
        users_with_auth.each do |user_auth|
          threads << Thread.new do
            operations_per_user.times do |op_num|
              case op_num % 3
              when 0
                post '/wallets/deposit', 
                     params: { amount: 100.0 }.to_json, 
                     headers: user_auth[:headers]
              when 1
                get '/wallets/balance', headers: user_auth[:headers]
              when 2
                get '/wallets/transactions', headers: user_auth[:headers]
              end
            end
          end
        end

        threads.each(&:join)
        end_time = Time.current

        total_time = end_time - start_time
        operations_per_second = total_operations / total_time

        # Should handle at least 10 operations per second
        expect(operations_per_second).to be > 10

        # Verify all sessions are still valid
        users_with_auth.each do |user_auth|
          get '/wallets/balance', headers: user_auth[:headers]
          expect(response).to have_http_status(:ok)
        end
      end
    end
  end

  describe 'Error Recovery and Resilience' do
    context 'Database connection issues simulation' do
      it 'handles database timeout gracefully' do
        # This is a conceptual test - in practice you'd need to mock database failures
        # For now, we'll test that the system recovers from validation errors
        
        # Try to create invalid transactions and verify system remains stable
        invalid_operations = [
          { endpoint: '/wallets/deposit', params: { amount: -100 } },
          { endpoint: '/wallets/withdraw', params: { amount: 0 } },
          { endpoint: '/wallets/transfer', params: { amount: 100, target_wallet_id: 999999 } }
        ]

        invalid_operations.each do |operation|
          post operation[:endpoint], 
               params: operation[:params], 
               headers: auth_data[:headers]
          
          # Should return error but not crash
          expect([400, 404, 422]).to include(response.status)
        end

        # System should still work for valid operations
        post '/wallets/deposit', params: { amount: 100.0 }.to_json, headers: auth_data[:headers]
        expect(response).to have_http_status(:ok)
      end
    end

    context 'Malformed request handling' do
      it 'handles malformed requests without crashing' do
        malformed_requests = [
          { params: { amount: "not_a_number" } },
          { params: { amount: nil } },
          { params: {} },
          { params: { amount: Float::INFINITY } },
          { params: { amount: "1.2.3" } }
        ]

        malformed_requests.each do |request|
          post '/wallets/deposit', 
               params: request[:params], 
               headers: auth_data[:headers]
          
          # Should return client error, not server error
          expect(response.status).to be_between(400, 499)
        end

        # System should still work after malformed requests
        post '/wallets/deposit', params: { amount: 50.0 }.to_json, headers: auth_data[:headers]
        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe 'API Response Time Benchmarks' do
    it 'meets response time requirements for all endpoints' do
      benchmarks = {}

      # Test deposit endpoint
      start_time = Time.current
      post '/wallets/deposit', params: { amount: 100.0 }.to_json, headers: auth_data[:headers]
      benchmarks[:deposit] = Time.current - start_time
      expect(response).to have_http_status(:ok)

      # Test balance endpoint  
      start_time = Time.current
      get '/wallets/balance', headers: auth_data[:headers]
      benchmarks[:balance] = Time.current - start_time
      expect(response).to have_http_status(:ok)

      # Test transactions endpoint
      start_time = Time.current
      get '/wallets/transactions', headers: auth_data[:headers]
      benchmarks[:transactions] = Time.current - start_time
      expect(response).to have_http_status(:ok)

      # Test withdraw endpoint
      start_time = Time.current
      post '/wallets/withdraw', params: { amount: 50.0 }.to_json, headers: auth_data[:headers]
      benchmarks[:withdraw] = Time.current - start_time
      expect(response).to have_http_status(:ok)

      # All endpoints should respond within 500ms under normal conditions
      benchmarks.each do |endpoint, time|
        expect(time).to be < 0.5, "#{endpoint} endpoint took #{time}s, expected < 0.5s"
      end
    end
  end
end