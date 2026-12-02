class CreateWalletTransactions < ActiveRecord::Migration[8.1]
  def change
    create_table :wallet_transactions do |t|
      t.string :type, null: false
      t.references :source_wallet, null: true, foreign_key: { to_table: :wallets }
      t.references :target_wallet, null: true, foreign_key: { to_table: :wallets }
      t.decimal :amount, precision: 15, scale: 2, null: false
      t.string :description
      t.string :idempotency_key

      t.timestamps
    end

    add_index :wallet_transactions, :idempotency_key, unique: true
    add_check_constraint :wallet_transactions, "amount > 0", name: "wallet_transactions_amount_positive"
  end
end
