class CreateCreditTransactions < ActiveRecord::Migration[8.1]
  def change
    create_table :credit_transactions do |t|
      t.references :account, null: false, foreign_key: true
      t.references :lead, null: true, foreign_key: true
      t.references :verification, null: true, foreign_key: true
      t.integer :kind, null: false, default: 0
      t.integer :amount, null: false
      t.integer :balance_after, null: false
      t.string :description
      t.timestamps
    end

    add_index :credit_transactions, [ :verification_id, :kind ],
              unique: true, where: "verification_id IS NOT NULL"
  end
end
