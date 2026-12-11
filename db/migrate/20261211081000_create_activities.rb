class CreateActivities < ActiveRecord::Migration[8.1]
  def change
    create_table :activities do |t|
      t.references :account, null: false, foreign_key: true
      t.references :lead, null: true, foreign_key: true
      t.references :verification, null: true, foreign_key: true
      t.string :kind, null: false
      t.string :message
      t.jsonb :payload, null: false, default: {}
      t.datetime :occurred_at, null: false
      t.timestamps
    end

    add_index :activities, [ :lead_id, :occurred_at ]
  end
end
