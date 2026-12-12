# frozen_string_literal: true

class Activity < ApplicationRecord
  acts_as_tenant :account

  KINDS = %w[
    session_started field_captured lead_received verification_started
    verification_blocked layer_result verdict certificate_issued
  ].freeze

  belongs_to :account
  belongs_to :lead, optional: true
  belongs_to :verification, optional: true

  validates :kind, presence: true, inclusion: { in: KINDS }
  validates :occurred_at, presence: true

  scope :chronological, -> { order(occurred_at: :asc) }
  scope :recent, -> { order(occurred_at: :desc) }

  def self.record!(account:, kind:, message: nil, lead: nil, verification: nil,
                   payload: {}, initiator: "system", result: "info")
    account.activities.create!(
      lead: lead,
      verification: verification,
      kind: kind,
      message: message,
      payload: payload,
      initiator: initiator,
      result: result,
      occurred_at: Time.current
    )
  end
end
