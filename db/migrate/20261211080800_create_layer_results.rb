class CreateLayerResults < ActiveRecord::Migration[8.1]
  def change
    create_table :layer_results do |t|
      t.references :verification, null: false, foreign_key: true
      t.references :layer, null: true, foreign_key: true
      t.string :layer_key, null: false
      t.integer :state, null: false, default: 0
      t.integer :outcome, null: false, default: 0
      t.decimal :weight, precision: 5, scale: 2, null: false, default: 0
      t.decimal :points, precision: 6, scale: 2, null: false, default: 0
      t.text :detail
      t.jsonb :raw_payload, null: false, default: {}
      t.integer :duration_ms
      t.timestamps
    end

    add_index :layer_results, [ :verification_id, :layer_key ], unique: true
  end
end
