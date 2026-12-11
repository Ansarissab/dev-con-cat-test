# frozen_string_literal: true

class Verification < ApplicationRecord
  acts_as_tenant :account

  STATUSES = { pending: 0, running: 1, completed: 2, failed: 3, on_hold: 4 }.freeze
  VERDICTS = { unrated: 0, accept: 1, review: 2, reject: 3 }.freeze

  enum :status, STATUSES
  enum :verdict, VERDICTS, scopes: false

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
  scope :finished, -> { where(status: %i[completed failed on_hold]) }
end
