class WalletTransaction < ApplicationRecord
  module Types
    CREDIT   = "Credit"
    DEBIT    = "Debit"
    TRANSFER = "Transfer"
    ALL      = [ CREDIT, DEBIT, TRANSFER ].freeze
  end

  belongs_to :source_wallet, class_name: 'Wallet', optional: true
  belongs_to :target_wallet, class_name: 'Wallet', optional: true

  normalizes :idempotency_key, with: ->(key) { key.strip.presence }

  validates :type, presence: true, inclusion: { in: Types::ALL }
  validates :amount, presence: true, numericality: { greater_than: 0 }
  validates :idempotency_key, uniqueness: true, allow_nil: true

  before_destroy :prevent_destroy

  def readonly?
    persisted?
  end

  private

  def prevent_destroy
    raise ActiveRecord::ReadOnlyRecord, "Immutable, Wallet transaction cannot be destroyed"
  end

  def sufficient_source_balance
    return if source_wallet.blank? || amount.blank?

    if source_wallet.balance < amount
      errors.add(:amount, "exceeds available balance")
    end
  end

end
