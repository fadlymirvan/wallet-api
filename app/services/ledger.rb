class Ledger
  class << self
    def deposit(wallet:, amount:, description: nil, idempotency_key: nil)
      key = normalize_key(idempotency_key)
      execute(wallet_ids: [ wallet.id ], idempotency_key: key) do
        Credit.create!(target_wallet: wallet, amount: amount, description: description, idempotency_key: key)
      end
    end

    def withdraw(wallet:, amount:, description: nil, idempotency_key: nil)
      key = normalize_key(idempotency_key)
      execute(wallet_ids: [ wallet.id ], idempotency_key: key) do
        Debit.create!(source_wallet: wallet, amount: amount, description: description, idempotency_key: key)
      end
    end

    def transfer(source_wallet:, target_wallet:, amount:, description: nil, idempotency_key: nil)
      key = normalize_key(idempotency_key)
      execute(wallet_ids: [ source_wallet.id, target_wallet.id ], idempotency_key: key) do
        Transfer.create!(source_wallet: source_wallet, target_wallet: target_wallet, amount: amount, description: description, idempotency_key: key)
      end
    end

    private

    def normalize_key(idempotency_key)
      idempotency_key&.to_s&.strip.presence
    end

    def execute(wallet_ids:, idempotency_key:)
      ActiveRecord::Base.transaction do
        if idempotency_key.present?
          existing = WalletTransaction.find_by(idempotency_key: idempotency_key)
          return existing if existing.present?
        end

        Wallet.where(id: wallet_ids.compact.uniq.sort).order(:id).lock.load

        yield
      end
    end
  end
end