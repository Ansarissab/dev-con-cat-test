# frozen_string_literal: true

class PixelLayer < ApplicationRecord
  belongs_to :pixel
  belongs_to :layer

  validates :layer_id, uniqueness: { scope: :pixel_id }
  validate :layer_enabled_on_account

  scope :enabled, -> { where(enabled: true) }

  private

  def layer_enabled_on_account
    return if pixel.blank? || layer.blank?

    enabled = ActsAsTenant.without_tenant do
      AccountLayer.where(account_id: pixel.account_id, layer_id: layer_id, enabled: true).exists?
    end

    errors.add(:layer, "is not enabled for the account") unless enabled
  end
end
