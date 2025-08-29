require 'rails_helper'

RSpec.describe User, type: :model do
  subject { build(:user) }

  describe 'validations' do
    it { should validate_presence_of(:name) }
    it { should validate_presence_of(:email) }
    it { should validate_uniqueness_of(:email).case_insensitive }
    it { should allow_value('user@example.com').for(:email) }
    it { should_not allow_value('invalid-email').for(:email) }
    
    # has_secure_password provides password validation
    it { should have_secure_password }
  end

  describe 'associations' do
    it { should have_one(:wallet).dependent(:destroy) }
    it { should have_many(:sessions).dependent(:destroy) }
  end

  describe 'callbacks' do
    it 'creates a wallet after creation' do
      user = User.create!(name: "Test User", email: "test@example.com", password: "password123")
      expect(user.wallet).to be_present
      expect(user.wallet.balance).to eq(0.0)
      expect(user.wallet.owner).to eq(user)
    end

    it 'creates a wallet with correct owner type' do
      user = User.create!(name: "Test User", email: "test@example.com", password: "password123")
      expect(user.wallet.owner_type).to eq("User")
      expect(user.wallet.owner_id).to eq(user.id)
    end
  end

  describe '#authenticate' do
    let(:user) { User.create!(name: "Test User", email: "test@example.com", password: "password123") }

    it 'returns user when password is correct' do
      expect(user.authenticate('password123')).to eq(user)
    end

    it 'returns false when password is incorrect' do
      expect(user.authenticate('wrongpassword')).to be_falsey
    end
  end

  describe '#cleanup_expired_sessions' do
    let(:user) { User.create!(name: "Test User", email: "test@example.com", password: "password123") }

    it 'removes expired sessions' do
      # Create active session
      active_session = user.sessions.create!(
        token_hash: 'active_hash',
        refresh_token_hash: 'active_refresh_hash',
        expires_at: 1.hour.from_now
      )

      # Create expired session
      expired_session = user.sessions.create!(
        token_hash: 'expired_hash',
        refresh_token_hash: 'expired_refresh_hash',
        expires_at: 1.hour.ago
      )

      expect(user.sessions.count).to eq(2)

      user.cleanup_expired_sessions

      expect(user.sessions.count).to eq(1)
      expect(user.sessions.first).to eq(active_session)
    end

    it 'does not remove active sessions' do
      active_session = user.sessions.create!(
        token_hash: 'active_hash',
        refresh_token_hash: 'active_refresh_hash',
        expires_at: 1.hour.from_now
      )

      user.cleanup_expired_sessions

      expect(user.sessions.count).to eq(1)
      expect(user.sessions.first).to eq(active_session)
    end
  end

  describe 'case insensitive email' do
    let!(:user) { User.create!(name: "Test User", email: "test@example.com", password: "password123") }

    it 'prevents creation of user with same email in different case' do
      duplicate_user = User.new(name: "Another User", email: "TEST@EXAMPLE.COM", password: "password123")
      expect(duplicate_user).not_to be_valid
      expect(duplicate_user.errors[:email]).to include("has already been taken")
    end
  end

  describe 'password validation' do
    it 'requires minimum password length' do
      user = build(:user, password: 'short')
      expect(user).not_to be_valid
      expect(user.errors[:password]).to include('is too short (minimum is 6 characters)')
    end

    it 'accepts valid password length' do
      user = build(:user, password: 'password123')
      expect(user).to be_valid
    end

    it 'encrypts password on creation' do
      user = create(:user, password: 'password123')
      expect(user.password_digest).to be_present
      expect(user.password_digest).not_to eq('password123')
    end

    it 'encrypts password on update' do
      user = create(:user, password: 'password123')
      old_digest = user.password_digest

      user.update!(password: 'newpassword123')
      expect(user.password_digest).not_to eq(old_digest)
    end
  end
end