class CreateLayers < ActiveRecord::Migration[8.1]
  def change
    create_table :layers do |t|
      t.string :key, null: false
      t.string :name, null: false
      t.integer :credit_cost, null: false, default: 1
      t.boolean :active, null: false, default: true
      t.timestamps
    end

    add_index :layers, :key, unique: true
  end
end
