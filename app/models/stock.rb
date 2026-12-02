class Stock < ApplicationRecord
  include Walletable

  normalizes :symbol, with: -> (symbol) { symbol.strip.upcase }

  validates :name, presence: true
  validates :symbol, presence: true, uniqueness: true

end
