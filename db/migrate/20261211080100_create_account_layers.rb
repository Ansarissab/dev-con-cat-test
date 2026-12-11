class CreateAccountLayers < ActiveRecord::Migration[8.1]
  def change
    create_table :account_layers do |t|
      t.references :account, null: false, foreign_key: true
      t.references :layer, null: false, foreign_key: true
      t.boolean :enabled, null: false, default: true
      t.timestamps
    end

    add_index :account_layers, [ :account_id, :layer_id ], unique: true
  end
end
