class Debit < WalletTransaction
  validates :source_wallet, presence: true
  validates :target_wallet, absence: true
  validate :sufficient_source_balance
end
