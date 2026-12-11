# frozen_string_literal: true

class PixelLayer < ApplicationRecord
  belongs_to :pixel
  belongs_to :layer

  validates :layer_id, uniqueness: { scope: :pixel_id }

  scope :enabled, -> { where(enabled: true) }
end
