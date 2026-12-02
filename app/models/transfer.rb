class Transfer < WalletTransaction
  validates :source_wallet, presence: true
  validates :target_wallet, presence: true
  validate :different_wallets
  validate :sufficient_source_balance

  private

  def different_wallets
    return if source_wallet_id.blank? || target_wallet_id.blank?

    if source_wallet_id == target_wallet_id
      errors.add(:target_wallet, "must be different from source wallet")
    end
  end
end
