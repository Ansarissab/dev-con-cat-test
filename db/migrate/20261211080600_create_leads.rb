class CreateLeads < ActiveRecord::Migration[8.1]
  def change
    create_table :leads do |t|
      t.references :account, null: false, foreign_key: true
      t.references :pixel, null: false, foreign_key: true
      t.references :visit, null: true, foreign_key: true
      t.string :external_id
      t.string :first_name, null: false
      t.string :last_name, null: false
      t.string :email, null: false
      t.string :phone, null: false
      t.inet :ip_address
      t.string :user_agent
      t.string :landing_page_url, null: false
      t.string :campaign
      t.string :trusted_form_cert_url
      t.integer :form_dwell_ms, null: false, default: 0
      t.datetime :captured_at, null: false
      t.datetime :submitted_at, null: false
      t.integer :status, null: false, default: 0
      t.timestamps
    end

    add_index :leads, :external_id, unique: true
    add_index :leads, [ :account_id, :email ]
    add_index :leads, [ :account_id, :phone ]
  end
end
