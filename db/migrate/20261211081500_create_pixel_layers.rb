# frozen_string_literal: true

class CreatePixelLayers < ActiveRecord::Migration[8.1]
  def change
    create_table :pixel_layers do |t|
      t.references :pixel, null: false, foreign_key: true
      t.references :layer, null: false, foreign_key: true
      t.boolean :enabled, null: false, default: true
      t.timestamps
    end

    add_index :pixel_layers, [ :pixel_id, :layer_id ], unique: true
  end
end
