require 'rails_helper'

RSpec.describe Transfer, type: :model do
  let(:user1) { User.create!(name: "User 1", email: "user1@example.com", password: "password") }
  let(:user2) { User.create!(name: "User 2", email: "user2@example.com", password: "password") }
  let(:wallet1) { user1.wallet }
  let(:wallet2) { user2.wallet }

  describe 'validations' do
    it 'validates source_wallet is required' do
      transfer = Transfer.new(target_wallet: wallet2, amount: 100)
      expect(transfer).not_to be_valid
      expect(transfer.errors[:source_wallet]).to include("can't be blank")
    end

    it 'validates target_wallet is required' do
      transfer = Transfer.new(source_wallet: wallet1, amount: 100)
      expect(transfer).not_to be_valid
      expect(transfer.errors[:target_wallet]).to include("can't be blank")
    end

    it 'validates source and target wallets are different' do
      transfer = Transfer.new(source_wallet: wallet1, target_wallet: wallet1, amount: 100)
      expect(transfer).not_to be_valid
      expect(transfer.errors[:base]).to include("Source and target wallet cannot be the same")
    end

    it 'is valid with different source and target wallets' do
      transfer = Transfer.new(source_wallet: wallet1, target_wallet: wallet2, amount: 100)
      expect(transfer).to be_valid
    end
  end
end