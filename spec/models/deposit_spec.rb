require 'rails_helper'

RSpec.describe Deposit, type: :model do
  let(:user) { User.create!(name: "Test User", email: "test@example.com", password: "password") }
  let(:wallet) { user.wallet }

  describe 'validations' do
    it 'validates source_wallet is nil' do
      deposit = Deposit.new(
        source_wallet: wallet,
        target_wallet: wallet,
        amount: 100
      )
      expect(deposit).not_to be_valid
      expect(deposit.errors[:source_wallet]).to include("must be nil for deposits")
    end

    it 'validates target_wallet is required' do
      deposit = Deposit.new(amount: 100)
      expect(deposit).not_to be_valid
      expect(deposit.errors[:target_wallet]).to include("can't be blank")
    end

    it 'is valid with target_wallet and amount' do
      deposit = Deposit.new(target_wallet: wallet, amount: 100)
      expect(deposit).to be_valid
    end
  end
end