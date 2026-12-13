# frozen_string_literal: true

class Account < ApplicationRecord
  include PubliclyIdentifiable

  public_id_prefix "acct_"

  PLANS = { starter: 0, growth: 1, enterprise: 2 }.freeze
  STATUSES = { active: 0, past_due: 1, canceled: 2 }.freeze

  enum :plan, PLANS
  enum :status, STATUSES

  has_many :users, dependent: :destroy
  has_many :account_layers, dependent: :destroy
  has_many :layers, -> { where(account_layers: { enabled: true }) }, through: :account_layers
  has_many :pixels, dependent: :destroy
  has_many :visits, dependent: :destroy
  has_many :crm_records, dependent: :destroy
  has_many :consensus_policies, dependent: :destroy
  has_many :leads, dependent: :destroy
  has_many :verifications, dependent: :destroy
  has_many :consent_certificates, dependent: :destroy
  has_many :activities, dependent: :destroy
  has_many :credit_transactions, dependent: :destroy

  validates :company_name, presence: true
  validates :external_id, presence: true, uniqueness: true
  validates :monthly_credit_allowance, :credits_used_this_cycle,
            :credits_remaining, :avg_daily_burn,
            numericality: { greater_than_or_equal_to: 0 }

  def enabled_layer_keys
    entries = ActsAsTenant.without_tenant do
      if account_layers.loaded?
        account_layers.select(&:enabled?).to_a
      else
        account_layers.enabled.includes(:layer).to_a
      end
    end

    entries.map { |entry| entry.layer.key }
  end

  def low_credits?
    credits_remaining <= avg_daily_burn
  end

  def runway_days
    return nil if avg_daily_burn.zero?

    (credits_remaining.to_f / avg_daily_burn).round(1)
  end

  def at_risk?
    past_due? || low_credits?
  end
end
