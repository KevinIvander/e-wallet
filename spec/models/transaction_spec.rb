require 'rails_helper'

RSpec.describe Transaction, type: :model do
  let(:user) { User.create!(name: "Test User", email: "test@example.com", password: "password") }
  let(:wallet) { user.wallet }

  describe 'validations' do
    it 'validates presence of amount' do
      transaction = Transaction.new(type: 'Deposit', target_wallet: wallet)
      expect(transaction).not_to be_valid
      expect(transaction.errors[:amount]).to include("can't be blank")
    end

    it 'validates amount is positive' do
      transaction = Transaction.new(type: 'Deposit', target_wallet: wallet, amount: -10)
      expect(transaction).not_to be_valid
      expect(transaction.errors[:amount]).to include("must be greater than 0")
    end

    it 'validates presence of type' do
      transaction = Transaction.new(target_wallet: wallet, amount: 100)
      expect(transaction).not_to be_valid
      expect(transaction.errors[:type]).to include("can't be blank")
    end
  end

  describe 'associations' do
    it { should belong_to(:source_wallet).class_name('Wallet').optional }
    it { should belong_to(:target_wallet).class_name('Wallet').optional }
  end
end