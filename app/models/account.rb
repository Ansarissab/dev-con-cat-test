# frozen_string_literal: true

class Account < ApplicationRecord
  PLANS = { starter: 0, growth: 1, enterprise: 2 }.freeze
  STATUSES = { active: 0, past_due: 1, canceled: 2 }.freeze

  enum :plan, PLANS
  enum :status, STATUSES

  has_many :users, dependent: :destroy

  validates :company_name, :external_id, presence: true
  validates :external_id, uniqueness: true
  validates :monthly_credit_allowance, :credits_used_this_cycle,
            :credits_remaining, :avg_daily_burn,
            numericality: { greater_than_or_equal_to: 0 }
end
