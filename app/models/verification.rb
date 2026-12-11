# frozen_string_literal: true

class Verification < ApplicationRecord
  acts_as_tenant :account

  STATUSES = { queued: 0, running: 1, completed: 2, failed: 3, blocked: 4 }.freeze
  VERDICTS = { pending: 0, accepted: 1, review: 2, rejected: 3 }.freeze

  enum :status, STATUSES
  enum :verdict, VERDICTS

  belongs_to :account
  belongs_to :lead
  belongs_to :consensus_policy, optional: true

  has_many :layer_results, dependent: :destroy
  has_one :consent_certificate, dependent: :destroy
  has_many :activities, dependent: :nullify
  has_many :credit_transactions, dependent: :nullify

  validates :score, numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 100 }
  validates :credits_charged, numericality: { greater_than_or_equal_to: 0, only_integer: true }

  scope :recent, -> { order(created_at: :desc) }
  scope :finished, -> { where(status: %i[completed failed blocked]) }
end
