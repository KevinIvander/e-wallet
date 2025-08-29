class CreateTransactions < ActiveRecord::Migration[7.2]
  def change
    create_table :transactions do |t|
      t.string :type
      t.decimal :amount, precision: 15, scale: 2
      t.integer :source_wallet_id
      t.integer :target_wallet_id
      t.json :metadata

      t.timestamps
    end

    add_index :transactions, :source_wallet_id
    add_index :transactions, :target_wallet_id
    add_index :transactions, :type
  end
end
