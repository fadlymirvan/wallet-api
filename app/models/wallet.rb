class Wallet < ApplicationRecord
  belongs_to :owner, polymorphic: true

  validates :owner_id, uniqueness: { scope: :owner_type }

  def balance
    BigDecimal("0")
  end

end
