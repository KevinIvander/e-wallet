require 'rails_helper'

RSpec.describe Team, type: :model do
  describe 'validations' do
    subject { build(:team) }
    
    it { should validate_presence_of(:name) }
    it { should validate_uniqueness_of(:name).case_insensitive }
    it { should validate_length_of(:name).is_at_least(2) }
  end

  describe 'associations' do
    it { should have_one(:wallet).dependent(:destroy) }
  end

  describe 'callbacks' do
    it 'creates a wallet after creation' do
      team = Team.create!(name: "Development Team")
      
      expect(team.wallet).to be_present
      expect(team.wallet.balance).to eq(0.0)
      expect(team.wallet.owner).to eq(team)
    end

    it 'creates a wallet with correct owner type' do
      team = Team.create!(name: "Development Team")
      
      expect(team.wallet.owner_type).to eq("Team")
      expect(team.wallet.owner_id).to eq(team.id)
    end
  end

  describe 'case insensitive name' do
    let!(:team) { Team.create!(name: "Development Team") }

    it 'prevents creation of team with same name in different case' do
      duplicate_team = Team.new(name: "DEVELOPMENT TEAM")
      
      expect(duplicate_team).not_to be_valid
      expect(duplicate_team.errors[:name]).to include("has already been taken")
    end
  end

  describe 'name formatting' do
    it 'accepts valid team names' do
      valid_names = [
        "Dev Team",
        "Marketing Department",
        "Quality Assurance Team",
        "R&D Division"
      ]

      valid_names.each do |name|
        team = Team.new(name: name)
        expect(team).to be_valid, "#{name} should be valid"
      end
    end
  end

  describe 'name validation' do
    it 'requires minimum length for name' do
      team = Team.new(name: "A")
      
      expect(team).not_to be_valid
      expect(team.errors[:name]).to include("is too short (minimum is 2 characters)")
    end

    it 'accepts names with minimum length' do
      team = Team.new(name: "IT")
      
      expect(team).to be_valid
    end
  end

  describe 'wallet dependency' do
    it 'destroys associated wallet when team is destroyed' do
      team = Team.create!(name: "Test Team")
      wallet_id = team.wallet.id

      team.destroy!

      expect(Wallet.find_by(id: wallet_id)).to be_nil
    end
  end
end