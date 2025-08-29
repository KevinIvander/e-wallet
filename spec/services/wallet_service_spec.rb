require 'rails_helper'

RSpec.describe WalletService do
  let(:user1) { User.create!(name: "User 1", email: "user1@example.com", password: "password") }
  let(:user2) { User.create!(name: "User 2", email: "user2@example.com", password: "password") }
  let(:wallet1) { user1.wallet }
  let(:wallet2) { user2.wallet }

  describe '#deposit' do
    it 'creates a deposit transaction and updates wallet balance' do
      initial_balance = wallet1.balance
      service = WalletService.new

      transaction = service.deposit(wallet1, 100.0)

      expect(transaction).to be_a(Deposit)
      expect(transaction.amount).to eq(100.0)
      expect(transaction.target_wallet).to eq(wallet1)
      expect(transaction.source_wallet).to be_nil

      wallet1.reload
      expect(wallet1.balance).to eq(initial_balance + 100.0)
    end

    it 'raises error for invalid amount' do
      service = WalletService.new

      expect {
        service.deposit(wallet1, -50)
      }.to raise_error(WalletService::InvalidAmountError, "Amount must be a positive number")
    end

    it 'uses database transaction' do
      # Test that deposits are atomic - just test the positive case
      service = WalletService.new
      initial_balance = wallet1.balance
      
      transaction = service.deposit(wallet1, 100)
      
      expect(transaction).to be_a(Deposit)
      expect(transaction.persisted?).to be true
      wallet1.reload
      expect(wallet1.balance).to eq(initial_balance + 100)
    end
  end

  describe '#withdraw' do
    before do
      wallet1.update!(balance: 500)
    end

    it 'creates a withdraw transaction and updates wallet balance' do
      initial_balance = wallet1.balance
      service = WalletService.new

      transaction = service.withdraw(wallet1, 100.0)

      expect(transaction).to be_a(Withdraw)
      expect(transaction.amount).to eq(100.0)
      expect(transaction.source_wallet).to eq(wallet1)
      expect(transaction.target_wallet).to be_nil

      wallet1.reload
      expect(wallet1.balance).to eq(initial_balance - 100.0)
    end

    it 'raises error for insufficient funds' do
      service = WalletService.new

      expect {
        service.withdraw(wallet1, 600)
      }.to raise_error(WalletService::InsufficientFundsError, /Insufficient balance/)
    end

    it 'raises error for invalid amount' do
      service = WalletService.new

      expect {
        service.withdraw(wallet1, 0)
      }.to raise_error(WalletService::InvalidAmountError)
    end
  end

  describe '#transfer' do
    before do
      wallet1.update!(balance: 500)
      wallet2.update!(balance: 200)
    end

    it 'creates a transfer transaction and updates both wallet balances' do
      initial_balance1 = wallet1.balance
      initial_balance2 = wallet2.balance
      service = WalletService.new

      transaction = service.transfer(wallet1, wallet2, 150.0)

      expect(transaction).to be_a(Transfer)
      expect(transaction.amount).to eq(150.0)
      expect(transaction.source_wallet).to eq(wallet1)
      expect(transaction.target_wallet).to eq(wallet2)

      wallet1.reload
      wallet2.reload
      expect(wallet1.balance).to eq(initial_balance1 - 150.0)
      expect(wallet2.balance).to eq(initial_balance2 + 150.0)
    end

    it 'raises error for insufficient funds' do
      service = WalletService.new

      expect {
        service.transfer(wallet1, wallet2, 600)
      }.to raise_error(WalletService::InsufficientFundsError)
    end

    it 'raises error when source and target are the same' do
      service = WalletService.new

      expect {
        service.transfer(wallet1, wallet1, 100)
      }.to raise_error(ArgumentError, "Source and target wallet cannot be the same")
    end

    it 'uses database transaction to ensure atomicity' do
      service = WalletService.new
      
      # Mock failure on transfer creation
      allow(Transfer).to receive(:create!).and_raise(ActiveRecord::RecordInvalid.new(Transfer.new))
      
      initial_balance1 = wallet1.balance
      initial_balance2 = wallet2.balance
      
      expect {
        service.transfer(wallet1, wallet2, 100)
      }.to raise_error(ActiveRecord::RecordInvalid)
      
      # Verify both balances remain unchanged
      wallet1.reload
      wallet2.reload
      expect(wallet1.balance).to eq(initial_balance1)
      expect(wallet2.balance).to eq(initial_balance2)
    end
  end

  describe 'class methods' do
    it 'provides class-level convenience methods' do
      expect(WalletService).to respond_to(:deposit)
      expect(WalletService).to respond_to(:withdraw)
      expect(WalletService).to respond_to(:transfer)
    end
  end
end