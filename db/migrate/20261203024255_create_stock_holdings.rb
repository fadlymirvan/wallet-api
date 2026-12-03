class CreateStockHoldings < ActiveRecord::Migration[8.1]
  def change
    create_table :stock_holdings do |t|
      t.references :user, null: false, foreign_key: true
      t.references :stock, null: false, foreign_key: true
      t.decimal :quantity, precision: 15, scale: 4, null: false, default: 0

      t.timestamps
    end

    add_index :stock_holdings, %i[user_id stock_id], unique: true
    add_check_constraint :stock_holdings, "quantity >= 0", name: "stock_holdings_quantity_non_negative"
  end
end
