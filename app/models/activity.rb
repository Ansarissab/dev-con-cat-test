# frozen_string_literal: true

class Activity < ApplicationRecord
  acts_as_tenant :account

  KINDS = %w[
    session_started field_captured lead_received verification_started
    layer_result verdict certificate_issued
  ].freeze

  belongs_to :account
  belongs_to :lead, optional: true
  belongs_to :verification, optional: true

  validates :kind, presence: true, inclusion: { in: KINDS }
  validates :occurred_at, presence: true

  scope :chronological, -> { order(occurred_at: :asc) }
  scope :recent, -> { order(occurred_at: :desc) }
end
