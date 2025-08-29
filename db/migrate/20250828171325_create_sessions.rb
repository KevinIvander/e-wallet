class CreateSessions < ActiveRecord::Migration[7.2]
  def change
    create_table :sessions do |t|
      t.references :user, null: false, foreign_key: true
      t.string :token_hash, null: false
      t.string :refresh_token_hash, null: false
      t.datetime :expires_at, null: false

      t.timestamps
    end

    add_index :sessions, :token_hash, unique: true
    add_index :sessions, :refresh_token_hash, unique: true
    add_index :sessions, :expires_at
  end
end
