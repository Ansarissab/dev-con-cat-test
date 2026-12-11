# frozen_string_literal: true

class AddPublicIds < ActiveRecord::Migration[8.1]
  TABLES = %i[accounts users leads crm_records].freeze

  def up
    TABLES.each { |table| add_column table, :public_id, :string }

    execute <<~SQL
      UPDATE accounts SET public_id = external_id
    SQL
    execute <<~SQL
      UPDATE leads SET public_id = external_id
    SQL
    execute <<~SQL
      UPDATE leads
      SET public_id = 'L-' || substr(md5(random()::text), 1, 6)
      WHERE public_id IS NULL
    SQL
    execute <<~SQL
      UPDATE crm_records SET public_id = external_id
    SQL
    execute <<~SQL
      UPDATE users SET public_id = 'u_' || substr(md5(random()::text), 1, 6)
    SQL

    TABLES.each do |table|
      add_index table, :public_id, unique: true
      change_column_null table, :public_id, false
    end
  end

  def down
    TABLES.each { |table| remove_column table, :public_id }
  end
end
