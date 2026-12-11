# frozen_string_literal: true

class LayerResult < ApplicationRecord
  STATES = { not_enabled: 0, not_applicable: 1, succeeded: 2, errored: 3, unavailable: 4 }.freeze
  OUTCOMES = { unknown: 0, passed: 1, warning: 2, failed: 3, skipped: 4 }.freeze

  enum :state, STATES
  enum :outcome, OUTCOMES

  belongs_to :verification
  belongs_to :layer, optional: true

  validates :layer_key, presence: true, uniqueness: { scope: :verification_id }
  validates :weight, :points, numericality: true

  scope :chronological, -> { order(:created_at) }

  delegate :account, to: :verification
end
