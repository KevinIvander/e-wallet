class Team < ApplicationRecord
  has_one :wallet, as: :owner, dependent: :destroy

  validates :name, presence: true, 
                   uniqueness: { case_sensitive: false },
                   length: { minimum: 2 }

  after_create :create_wallet

  private

  def create_wallet
    self.create_wallet!
  end
end
