class Stock < ApplicationRecord
  has_one :wallet, as: :owner, dependent: :destroy

  validates :symbol, presence: true, 
                     uniqueness: { case_sensitive: false },
                     length: { minimum: 1, maximum: 10 }
  validates :name, presence: true,
                   length: { minimum: 2 }

  before_save :upcase_symbol

  after_create :create_wallet

  private

  def create_wallet
    self.create_wallet!
  end

  def upcase_symbol
    self.symbol = symbol.upcase if symbol.present?
  end
end
