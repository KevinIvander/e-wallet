class Transaction < ApplicationRecord
  belongs_to :source_wallet, class_name: 'Wallet', optional: true
  belongs_to :target_wallet, class_name: 'Wallet', optional: true

  validates :amount, presence: true, numericality: { greater_than: 0 }
  validates :type, presence: true

  scope :deposits, -> { where(type: 'Deposit') }
  scope :withdrawals, -> { where(type: 'Withdraw') }
  scope :transfers, -> { where(type: 'Transfer') }
end
