class CreateConsentCertificates < ActiveRecord::Migration[8.1]
  def change
    create_table :consent_certificates do |t|
      t.references :account, null: false, foreign_key: true
      t.references :lead, null: false, foreign_key: true
      t.references :verification, null: false, foreign_key: true
      t.string :serial_number, null: false
      t.string :digest, null: false
      t.jsonb :payload, null: false, default: {}
      t.datetime :issued_at, null: false
      t.integer :status, null: false, default: 0
      t.timestamps
    end

    add_index :consent_certificates, :serial_number, unique: true
    add_index :consent_certificates, :digest, unique: true
  end
end
