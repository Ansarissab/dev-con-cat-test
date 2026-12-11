class CreateConsensusPolicies < ActiveRecord::Migration[8.1]
  def change
    create_table :consensus_policies do |t|
      t.references :account, null: false, foreign_key: true
      t.string :name, null: false
      t.jsonb :config, null: false, default: {}
      t.boolean :active, null: false, default: true
      t.timestamps
    end

    add_index :consensus_policies, [ :account_id, :name ], unique: true
  end
end
