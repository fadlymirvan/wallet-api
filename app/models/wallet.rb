class Wallet < ApplicationRecord
  module OwnerTypes
    USER  = "User"
    STOCK = "Stock"
  end

  belongs_to :owner, polymorphic: true

  has_many :incoming_transactions, class_name: "WalletTransaction", foreign_key: :target_wallet_id, dependent: :restrict_with_exception
  has_many :outgoing_transactions, class_name: "WalletTransaction", foreign_key: :source_wallet_id, dependent: :restrict_with_exception

  validates :owner_id, uniqueness: { scope: :owner_type }

  def balance
    incoming_transactions.sum(:amount) - outgoing_transactions.sum(:amount)
  end

  def transactions
    WalletTransaction.where(source_wallet_id: id)
                     .or(WalletTransaction.where(target_wallet_id: id))
                     .order(created_at: :desc, id: :desc)
  end

  def user_wallet?
    owner_type == OwnerTypes::USER
  end

  def owned_by?(entity)
    owner_type == entity.class.name && owner_id == entity.id
  end
end
