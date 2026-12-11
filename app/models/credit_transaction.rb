# frozen_string_literal: true

class CreditTransaction < ApplicationRecord
  acts_as_tenant :account

  KINDS = { charge: 0, refund: 1, grant: 2, adjustment: 3 }.freeze

  enum :kind, KINDS

  belongs_to :account
  belongs_to :lead, optional: true
  belongs_to :verification, optional: true

  validates :amount, numericality: { other_than: 0, only_integer: true }
  validates :balance_after, numericality: { greater_than_or_equal_to: 0, only_integer: true }

  scope :recent, -> { order(created_at: :desc) }
end
