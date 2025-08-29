class User < ApplicationRecord
  has_secure_password

  has_one :wallet, as: :owner, dependent: :destroy
  has_many :sessions, dependent: :destroy

  validates :name, presence: true
  validates :email, presence: true, uniqueness: { case_sensitive: false }, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 6 }, if: -> { new_record? || !password.nil? }

  after_create :create_wallet

  def cleanup_expired_sessions
    sessions.expired.delete_all
  end

  private

  def create_wallet
    build_wallet.save!
  end
end
