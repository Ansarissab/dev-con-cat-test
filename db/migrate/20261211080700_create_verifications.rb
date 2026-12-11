class CreateVerifications < ActiveRecord::Migration[8.1]
  def change
    create_table :verifications do |t|
      t.references :account, null: false, foreign_key: true
      t.references :lead, null: false, foreign_key: true
      t.references :consensus_policy, null: true, foreign_key: true
      t.integer :status, null: false, default: 0
      t.integer :verdict, null: false, default: 0
      t.decimal :score, precision: 5, scale: 2, null: false, default: 0
      t.jsonb :reason_codes, null: false, default: []
      t.text :summary
      t.jsonb :policy_snapshot, null: false, default: {}
      t.integer :credits_charged, null: false, default: 0
      t.datetime :started_at
      t.datetime :completed_at
      t.timestamps
    end

    add_index :verifications, [ :lead_id, :created_at ]
  end
end
