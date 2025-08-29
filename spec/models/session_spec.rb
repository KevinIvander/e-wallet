require 'rails_helper'

RSpec.describe Session, type: :model do
  let(:user) { User.create!(name: "Test User", email: "test@example.com", password: "password") }
  
  describe 'validations' do
    subject { Session.new(user: user, token_hash: 'test_token', refresh_token_hash: 'test_refresh', expires_at: 1.hour.from_now) }
    
    it { should validate_presence_of(:token_hash) }
    it { should validate_presence_of(:refresh_token_hash) }
    it { should validate_presence_of(:expires_at) }
    it { should validate_uniqueness_of(:token_hash) }
    it { should validate_uniqueness_of(:refresh_token_hash) }
  end

  describe 'associations' do
    it { should belong_to(:user) }
  end

  describe 'scopes' do
    let!(:active_session) { user.sessions.create!(token_hash: 'active', refresh_token_hash: 'active_refresh', expires_at: 1.hour.from_now) }
    let!(:expired_session) { user.sessions.create!(token_hash: 'expired', refresh_token_hash: 'expired_refresh', expires_at: 1.hour.ago) }

    describe '.active' do
      it 'returns only active sessions' do
        expect(Session.active).to include(active_session)
        expect(Session.active).not_to include(expired_session)
      end
    end

    describe '.expired' do
      it 'returns only expired sessions' do
        expect(Session.expired).to include(expired_session)
        expect(Session.expired).not_to include(active_session)
      end
    end
  end

  describe '#active?' do
    it 'returns true for active sessions' do
      session = user.sessions.build(expires_at: 1.hour.from_now)
      expect(session.active?).to be true
    end

    it 'returns false for expired sessions' do
      session = user.sessions.build(expires_at: 1.hour.ago)
      expect(session.active?).to be false
    end
  end

  describe '#expired?' do
    it 'returns false for active sessions' do
      session = user.sessions.build(expires_at: 1.hour.from_now)
      expect(session.expired?).to be false
    end

    it 'returns true for expired sessions' do
      session = user.sessions.build(expires_at: 1.hour.ago)
      expect(session.expired?).to be true
    end
  end

  describe '.cleanup_expired' do
    let!(:active_session) { user.sessions.create!(token_hash: 'active', refresh_token_hash: 'active_refresh', expires_at: 1.hour.from_now) }
    let!(:expired_session) { user.sessions.create!(token_hash: 'expired', refresh_token_hash: 'expired_refresh', expires_at: 1.hour.ago) }

    it 'removes expired sessions' do
      expect {
        Session.cleanup_expired
      }.to change { Session.count }.by(-1)
      
      expect(Session.exists?(expired_session.id)).to be false
      expect(Session.exists?(active_session.id)).to be true
    end
  end

  describe '.find_by_token' do
    let(:token) { 'test_token' }
    let(:token_hash) { Digest::SHA256.hexdigest(token) }
    let!(:session) { user.sessions.create!(token_hash: token_hash, refresh_token_hash: 'refresh', expires_at: 1.hour.from_now) }

    it 'finds session by token' do
      found_session = Session.find_by_token(token)
      expect(found_session).to eq(session)
    end

    it 'returns nil for non-existent token' do
      found_session = Session.find_by_token('non_existent_token')
      expect(found_session).to be_nil
    end

    it 'returns nil for expired session with valid token' do
      session.update!(expires_at: 1.hour.ago)
      found_session = Session.find_by_token(token)
      expect(found_session).to be_nil
    end
  end

  describe '.find_by_refresh_token' do
    let(:refresh_token) { 'test_refresh_token' }
    let(:refresh_token_hash) { Digest::SHA256.hexdigest(refresh_token) }
    let!(:session) { user.sessions.create!(token_hash: 'token', refresh_token_hash: refresh_token_hash, expires_at: 1.hour.from_now) }

    it 'finds session by refresh token' do
      found_session = Session.find_by_refresh_token(refresh_token)
      expect(found_session).to eq(session)
    end

    it 'returns nil for non-existent refresh token' do
      found_session = Session.find_by_refresh_token('non_existent_refresh_token')
      expect(found_session).to be_nil
    end
  end

  describe '#set_tokens' do
    let(:session) { user.sessions.build(expires_at: 1.hour.from_now) }
    let(:access_token) { 'access_token_123' }
    let(:refresh_token) { 'refresh_token_456' }

    it 'sets hashed tokens' do
      session.set_tokens(access_token, refresh_token)
      
      expect(session.token_hash).to eq(Digest::SHA256.hexdigest(access_token))
      expect(session.refresh_token_hash).to eq(Digest::SHA256.hexdigest(refresh_token))
    end
  end
end
