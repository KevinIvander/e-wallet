module WalletTestHelpers
  # Helper method to create polymorphic wallet owners
  def create_wallet_owners
    {
      user: User.create!(name: "Test User", email: "user@example.com", password: "password123"),
      team: Team.create!(name: "Test Team"),
      stock: Stock.create!(name: "Test Stock", symbol: "TEST")
    }
  end

  # Helper method to setup wallets with initial balances
  def setup_wallets_with_balance(owners, balance = 1000.0)
    owners.each do |type, owner|
      owner.wallet.update!(balance: balance)
    end
  end

  # Helper method to create sample transactions
  def create_sample_transactions(wallet, count = 5)
    transactions = []
    
    # Create some deposits
    (count / 2).times do |i|
      transaction = Deposit.create!(
        target_wallet: wallet,
        amount: 100.0 + (i * 50),
        created_at: (count - i).days.ago
      )
      transactions << transaction
    end

    # Create some withdrawals (if wallet has enough balance)
    remaining = count - (count / 2)
    if wallet.balance >= (remaining * 50)
      remaining.times do |i|
        transaction = Withdraw.create!(
          source_wallet: wallet,
          amount: 50.0,
          created_at: (remaining - i).days.ago
        )
        transactions << transaction
      end
    end

    transactions
  end

  # Helper method to create transfer between wallets
  def create_transfer_transaction(from_wallet, to_wallet, amount)
    Transfer.create!(
      source_wallet: from_wallet,
      target_wallet: to_wallet,
      amount: amount
    )
  end

  # Helper method to verify wallet balance consistency
  def verify_wallet_balance_consistency(wallet)
    calculated_balance = calculate_balance_from_transactions(wallet)
    expect(wallet.balance).to eq(calculated_balance), 
           "Wallet balance (#{wallet.balance}) doesn't match calculated balance (#{calculated_balance})"
  end

  # Helper method to calculate balance from transactions
  def calculate_balance_from_transactions(wallet)
    deposits = Deposit.where(target_wallet: wallet).sum(:amount)
    withdrawals = Withdraw.where(source_wallet: wallet).sum(:amount)
    incoming_transfers = Transfer.where(target_wallet: wallet).sum(:amount)
    outgoing_transfers = Transfer.where(source_wallet: wallet).sum(:amount)
    
    deposits + incoming_transfers - withdrawals - outgoing_transfers
  end

  # Helper method to simulate concurrent transactions
  def simulate_concurrent_transactions(wallet, operation, params, thread_count = 5)
    threads = []
    results = Queue.new
    
    thread_count.times do |i|
      threads << Thread.new do
        begin
          result = case operation
                  when :deposit
                    WalletService.new.deposit(wallet, params[:amount])
                  when :withdraw
                    WalletService.new.withdraw(wallet, params[:amount])
                  when :transfer
                    WalletService.new.transfer(wallet, params[:target_wallet], params[:amount])
                  end
          results.push({ success: true, result: result })
        rescue => e
          results.push({ success: false, error: e.message })
        end
      end
    end
    
    threads.each(&:join)
    
    # Collect results
    result_array = []
    result_array << results.pop until results.empty?
    result_array
  end

  # Helper method to create mock API responses for stock price testing
  def mock_stock_api_response(symbol, price, status = 200)
    response_body = [{ "symbol" => symbol, "price" => price }].to_json
    
    stub_request(:get, /latest-stock-price\.p\.rapidapi\.com/)
      .to_return(
        status: status,
        body: response_body,
        headers: { 'Content-Type' => 'application/json' }
      )
  end

  # Helper method to create multiple mock stock responses
  def mock_multiple_stock_responses(stock_data)
    stock_data.each do |data|
      mock_stock_api_response(data[:symbol], data[:price], data[:status] || 200)
    end
  end

  # Helper method to verify transaction attributes
  def verify_transaction_attributes(transaction, expected_attributes)
    expected_attributes.each do |attr, value|
      case attr
      when :amount
        expect(transaction.amount).to eq(value)
      when :source_wallet
        expect(transaction.source_wallet).to eq(value)
      when :target_wallet  
        expect(transaction.target_wallet).to eq(value)
      when :type
        expect(transaction.type).to eq(value)
      else
        expect(transaction.send(attr)).to eq(value)
      end
    end
  end

  # Helper method to create transaction test scenarios
  def transaction_scenarios
    [
      {
        name: "small amount",
        amount: 10.50,
        expected: { success: true }
      },
      {
        name: "large amount", 
        amount: 999999.99,
        expected: { success: true }
      },
      {
        name: "decimal precision",
        amount: 123.456789,
        expected: { success: true }
      },
      {
        name: "zero amount",
        amount: 0.0,
        expected: { success: false, error: /positive number/ }
      },
      {
        name: "negative amount",
        amount: -100.0,
        expected: { success: false, error: /positive number/ }
      }
    ]
  end

  # Helper method to test all transaction scenarios
  def test_transaction_scenarios_for(operation_type, &block)
    transaction_scenarios.each do |scenario|
      context "with #{scenario[:name]}" do
        if scenario[:expected][:success]
          it "successfully processes the transaction" do
            result = block.call(scenario[:amount])
            expect(result).to be_present
            expect(result.amount).to eq(scenario[:amount]) if result.respond_to?(:amount)
          end
        else
          it "raises appropriate error" do
            expect {
              block.call(scenario[:amount])
            }.to raise_error(scenario[:expected][:error])
          end
        end
      end
    end
  end

  # Helper method to cleanup test data
  def cleanup_wallet_test_data
    Transaction.destroy_all
    Session.destroy_all
    Wallet.destroy_all
    User.destroy_all
    Team.destroy_all
    Stock.destroy_all
  end
end