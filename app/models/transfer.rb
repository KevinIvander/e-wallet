class Transfer < Transaction
  validates :source_wallet, presence: true
  validates :target_wallet, presence: true
  validate :source_and_target_must_be_different

  private

  def source_and_target_must_be_different
    if source_wallet_id == target_wallet_id
      errors.add(:base, 'Source and target wallet cannot be the same')
    end
  end
end