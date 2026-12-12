# frozen_string_literal: true

class AccountLayer < ApplicationRecord
  acts_as_tenant :account

  belongs_to :account
  belongs_to :layer

  validates :layer_id, uniqueness: { scope: :account_id }

  after_update :disable_pixel_layers, if: :saved_change_to_enabled?

  scope :enabled, -> { where(enabled: true) }

  private

  def disable_pixel_layers
    return if enabled?

    ActsAsTenant.without_tenant do
      PixelLayer.joins(:pixel)
                .where(layer_id: layer_id, pixels: { account_id: account_id })
                .update_all(enabled: false)
    end
  end
end
