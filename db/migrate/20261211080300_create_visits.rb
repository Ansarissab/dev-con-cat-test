class CreateVisits < ActiveRecord::Migration[8.1]
  def change
    create_table :visits do |t|
      t.references :account, null: false, foreign_key: true
      t.references :pixel, null: false, foreign_key: true
      t.string :session_id, null: false
      t.string :page_url
      t.string :referrer
      t.string :user_agent
      t.inet :ip_address
      t.datetime :started_at, null: false
      t.timestamps
    end

    add_index :visits, :session_id, unique: true
  end
end
