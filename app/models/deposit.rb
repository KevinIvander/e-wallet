class Deposit < Transaction
  validates :source_wallet, absence: { message: "must be nil for deposits" }
  validates :target_wallet, presence: true
end