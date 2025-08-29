class Wallet < ApplicationRecord
  belongs_to :owner, polymorphic: true

  has_many :source_transactions, class_name: 'Transaction', foreign_key: 'source_wallet_id', dependent: :destroy
  has_many :target_transactions, class_name: 'Transaction', foreign_key: 'target_wallet_id', dependent: :destroy

  validates :balance, presence: true, numericality: { greater_than_or_equal_to: 0 }

  def transactions
    Transaction.where('source_wallet_id = ? OR target_wallet_id = ?', id, id)
  end

  def calculated_balance
    credit_amount = target_transactions.sum(:amount) || 0
    debit_amount = source_transactions.sum(:amount) || 0
    credit_amount - debit_amount
  end

  def balance_matches_calculated?
    balance == calculated_balance
  end
end
