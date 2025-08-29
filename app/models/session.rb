class Session < ApplicationRecord
  belongs_to :user

  validates :token_hash, presence: true, uniqueness: true
  validates :refresh_token_hash, presence: true, uniqueness: true
  validates :expires_at, presence: true

  scope :active, -> { where('expires_at > ?', Time.current) }
  scope :expired, -> { where('expires_at <= ?', Time.current) }

  def active?
    expires_at > Time.current
  end

  def expired?
    !active?
  end

  def self.cleanup_expired
    expired.delete_all
  end

  def self.find_by_token(token)
    token_hash = Digest::SHA256.hexdigest(token)
    active.find_by(token_hash: token_hash)
  end

  def self.find_by_refresh_token(refresh_token)
    refresh_token_hash = Digest::SHA256.hexdigest(refresh_token)
    active.find_by(refresh_token_hash: refresh_token_hash)
  end

  def set_tokens(access_token, refresh_token)
    self.token_hash = Digest::SHA256.hexdigest(access_token)
    self.refresh_token_hash = Digest::SHA256.hexdigest(refresh_token)
  end
end
