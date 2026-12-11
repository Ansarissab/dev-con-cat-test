# frozen_string_literal: true

FactoryBot.define do
  factory :account do
    sequence(:company_name) { |n| "Account #{n}" }
    sequence(:external_id) { |n| "acct_#{n}" }
    plan { :starter }
    status { :active }
    monthly_credit_allowance { 10_000 }
    credits_used_this_cycle { 0 }
    credits_remaining { 10_000 }
    avg_daily_burn { 100 }
    cycle_start { Date.current.beginning_of_month }
    cycle_end { Date.current.end_of_month }
    billing_contact { "billing@example.com" }
  end
end
