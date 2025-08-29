require 'rails_helper'

RSpec.describe Wallet, type: :model do
  let(:user) { User.create!(name: "Test User", email: "test@example.com", password: "password") }
  let(:wallet) { user.wallet }

  describe 'validations' do
    it 'validates presence of balance' do
      wallet.balance = nil
      expect(wallet).not_to be_valid
      expect(wallet.errors[:balance]).to include("can't be blank")
    end

    it 'validates balance is not negative' do
      wallet.balance = -10
      expect(wallet).not_to be_valid
      expect(wallet.errors[:balance]).to include("must be greater than or equal to 0")
    end
  end

  describe 'associations' do
    it { should belong_to(:owner) }
    it { should have_many(:source_transactions).class_name('Transaction').with_foreign_key('source_wallet_id') }
    it { should have_many(:target_transactions).class_name('Transaction').with_foreign_key('target_wallet_id') }
  end

  describe '#calculated_balance' do
    before do
      # Set initial balance to 1000
      wallet.update!(balance: 1000)
    end

    it 'calculates balance from transactions' do
      # Create deposit transaction
      Deposit.create!(target_wallet: wallet, amount: 500)
      # Create withdraw transaction
      Withdraw.create!(source_wallet: wallet, amount: 200)

      expect(wallet.calculated_balance).to eq(300) # 500 - 200
    end
  end

  describe '#balance_matches_calculated?' do
    it 'returns true when balance matches calculated balance' do
      wallet.update!(balance: 0)
      Deposit.create!(target_wallet: wallet, amount: 100)
      wallet.update!(balance: 100)

      expect(wallet.balance_matches_calculated?).to be true
    end

    it 'returns false when balance does not match calculated balance' do
      wallet.update!(balance: 50)
      Deposit.create!(target_wallet: wallet, amount: 100)

      expect(wallet.balance_matches_calculated?).to be false
    end
  end
end