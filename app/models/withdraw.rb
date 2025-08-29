class Withdraw < Transaction
  validates :target_wallet, absence: { message: "must be nil for withdrawals" }
  validates :source_wallet, presence: true
end