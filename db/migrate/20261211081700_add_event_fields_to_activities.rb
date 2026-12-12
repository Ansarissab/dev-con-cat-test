# frozen_string_literal: true

class AddEventFieldsToActivities < ActiveRecord::Migration[8.1]
  def change
    add_column :activities, :initiator, :string, null: false, default: "system"
    add_column :activities, :result, :string, null: false, default: "info"
    add_index :activities, [ :account_id, :occurred_at ]
  end
end
