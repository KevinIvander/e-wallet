require 'rails_helper'

RSpec.describe Withdraw, type: :model do
  let(:user) { User.create!(name: "Test User", email: "test@example.com", password: "password") }
  let(:wallet) { user.wallet }

  describe 'validations' do
    it 'validates target_wallet is nil' do
      withdraw = Withdraw.new(
        source_wallet: wallet,
        target_wallet: wallet,
        amount: 100
      )
      expect(withdraw).not_to be_valid
      expect(withdraw.errors[:target_wallet]).to include("must be nil for withdrawals")
    end

    it 'validates source_wallet is required' do
      withdraw = Withdraw.new(amount: 100)
      expect(withdraw).not_to be_valid
      expect(withdraw.errors[:source_wallet]).to include("can't be blank")
    end

    it 'is valid with source_wallet and amount' do
      withdraw = Withdraw.new(source_wallet: wallet, amount: 100)
      expect(withdraw).to be_valid
    end
  end
end