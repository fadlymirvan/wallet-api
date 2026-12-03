class Stock < ApplicationRecord
  include Walletable

  has_many :stock_holdings, dependent: :destroy

  normalizes :symbol, with: -> (symbol) { symbol.strip.upcase }

  validates :name, presence: true
  validates :symbol, presence: true, uniqueness: true

end
