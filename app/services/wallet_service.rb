class WalletService
  class InsufficientFundsError < StandardError; end
  class InvalidAmountError < StandardError; end

  def self.deposit(target_wallet, amount, metadata = {})
    new.deposit(target_wallet, amount, metadata)
  end

  def self.withdraw(source_wallet, amount, metadata = {})
    new.withdraw(source_wallet, amount, metadata)
  end

  def self.transfer(source_wallet, target_wallet, amount, metadata = {})
    new.transfer(source_wallet, target_wallet, amount, metadata)
  end

  def deposit(target_wallet, amount, metadata = {})
    validate_amount!(amount)
    
    ActiveRecord::Base.transaction do
      # Lock the target wallet for update
      locked_wallet = Wallet.lock.find(target_wallet.id)
      
      # Create deposit transaction
      transaction = Deposit.create!(
        target_wallet: locked_wallet,
        amount: amount,
        metadata: metadata
      )
      
      # Update wallet balance
      locked_wallet.update!(balance: locked_wallet.balance + amount)
      
      transaction
    end
  end

  def withdraw(source_wallet, amount, metadata = {})
    validate_amount!(amount)
    
    ActiveRecord::Base.transaction do
      # Lock the source wallet for update
      locked_wallet = Wallet.lock.find(source_wallet.id)
      
      # Check sufficient balance
      if locked_wallet.balance < amount
        raise InsufficientFundsError, "Insufficient balance. Available: #{locked_wallet.balance}, Requested: #{amount}"
      end
      
      # Create withdraw transaction
      transaction = Withdraw.create!(
        source_wallet: locked_wallet,
        amount: amount,
        metadata: metadata
      )
      
      # Update wallet balance
      locked_wallet.update!(balance: locked_wallet.balance - amount)
      
      transaction
    end
  end

  def transfer(source_wallet, target_wallet, amount, metadata = {})
    validate_amount!(amount)
    
    if source_wallet.id == target_wallet.id
      raise ArgumentError, "Source and target wallet cannot be the same"
    end
    
    ActiveRecord::Base.transaction do
      # Lock both wallets in consistent order to avoid deadlock
      wallet_ids = [source_wallet.id, target_wallet.id].sort
      locked_wallets = Wallet.lock.where(id: wallet_ids).order(:id).to_a
      
      locked_source = locked_wallets.find { |w| w.id == source_wallet.id }
      locked_target = locked_wallets.find { |w| w.id == target_wallet.id }
      
      # Check sufficient balance
      if locked_source.balance < amount
        raise InsufficientFundsError, "Insufficient balance. Available: #{locked_source.balance}, Requested: #{amount}"
      end
      
      # Create transfer transaction
      transaction = Transfer.create!(
        source_wallet: locked_source,
        target_wallet: locked_target,
        amount: amount,
        metadata: metadata
      )
      
      # Update wallet balances
      locked_source.update!(balance: locked_source.balance - amount)
      locked_target.update!(balance: locked_target.balance + amount)
      
      transaction
    end
  end

  private

  def validate_amount!(amount)
    unless amount.is_a?(Numeric) && amount > 0
      raise InvalidAmountError, "Amount must be a positive number"
    end
  end
end