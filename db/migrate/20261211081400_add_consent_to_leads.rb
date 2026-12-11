# frozen_string_literal: true

class AddConsentToLeads < ActiveRecord::Migration[8.1]
  def change
    add_column :leads, :consent_given, :boolean, null: false, default: false
    add_column :leads, :consent_at, :datetime
  end
end
