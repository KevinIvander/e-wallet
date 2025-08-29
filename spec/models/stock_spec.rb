require 'rails_helper'

RSpec.describe Stock, type: :model do
  describe 'validations' do
    subject { build(:stock) }
    
    it { should validate_presence_of(:name) }
    it { should validate_presence_of(:symbol) }
    it { should validate_uniqueness_of(:symbol).case_insensitive }
    it { should validate_length_of(:symbol).is_at_least(1).is_at_most(10) }
    it { should validate_length_of(:name).is_at_least(2) }
  end

  describe 'associations' do
    it { should have_one(:wallet).dependent(:destroy) }
  end

  describe 'callbacks' do
    it 'creates a wallet after creation' do
      stock = Stock.create!(
        name: "Apple Inc.",
        symbol: "AAPL"
      )
      expect(stock.wallet).to be_present
      expect(stock.wallet.balance).to eq(0.0)
      expect(stock.wallet.owner).to eq(stock)
    end

    it 'creates a wallet with correct owner type' do
      stock = Stock.create!(
        name: "Apple Inc.",
        symbol: "AAPL"
      )
      expect(stock.wallet.owner_type).to eq("Stock")
      expect(stock.wallet.owner_id).to eq(stock.id)
    end

    it 'converts symbol to uppercase before save' do
      stock = Stock.create!(
        name: "Apple Inc.",
        symbol: "aapl"
      )
      expect(stock.symbol).to eq("AAPL")
    end
  end

  describe 'case insensitive symbol' do
    let!(:stock) { Stock.create!(name: "Apple Inc.", symbol: "AAPL") }

    it 'prevents creation of stock with same symbol in different case' do
      duplicate_stock = Stock.new(
        name: "Apple Inc. Duplicate",
        symbol: "aapl"
      )
      expect(duplicate_stock).not_to be_valid
      expect(duplicate_stock.errors[:symbol]).to include("has already been taken")
    end
  end

  describe 'symbol validation' do
    it 'accepts valid stock symbols' do
      valid_symbols = ["AAPL", "GOOGL", "MSFT", "TSLA", "BRK.A", "BRK.B"]
      
      valid_symbols.each do |symbol|
        stock = Stock.new(name: "Test Company", symbol: symbol)
        expect(stock).to be_valid, "#{symbol} should be valid"
      end
    end

    it 'rejects symbols that are too long' do
      stock = Stock.new(name: "Test Company", symbol: "VERYLONGSYMBOL")
      expect(stock).not_to be_valid
      expect(stock.errors[:symbol]).to include("is too long (maximum is 10 characters)")
    end

    it 'rejects empty symbols' do
      stock = Stock.new(name: "Test Company", symbol: "")
      expect(stock).not_to be_valid
      expect(stock.errors[:symbol]).to include("can't be blank")
    end
  end

  describe 'name validation' do
    it 'rejects names that are too short' do
      stock = Stock.new(name: "A", symbol: "TEST")
      expect(stock).not_to be_valid
      expect(stock.errors[:name]).to include("is too short (minimum is 2 characters)")
    end

    it 'accepts company names with various formats' do
      valid_names = [
        "Apple Inc.",
        "Microsoft Corporation",
        "Alphabet Inc. Class A",
        "Tesla, Inc.",
        "Berkshire Hathaway Inc. Class A"
      ]

      valid_names.each do |name|
        stock = Stock.new(name: name, symbol: "TEST#{rand(1000)}")
        expect(stock).to be_valid, "#{name} should be valid"
      end
    end
  end

  describe 'wallet dependency' do
    it 'destroys associated wallet when stock is destroyed' do
      stock = Stock.create!(
        name: "Test Stock",
        symbol: "TEST"
      )
      wallet_id = stock.wallet.id

      stock.destroy!

      expect(Wallet.find_by(id: wallet_id)).to be_nil
    end
  end

  describe 'symbol normalization' do
    it 'normalizes symbol case on creation' do
      stock = Stock.create!(name: "Test Company", symbol: "test")
      expect(stock.symbol).to eq("TEST")
    end

    it 'normalizes symbol case on update' do
      stock = Stock.create!(name: "Test Company", symbol: "TEST")
      stock.update!(symbol: "updated")
      expect(stock.symbol).to eq("UPDATED")
    end
  end
end