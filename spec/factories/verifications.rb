# frozen_string_literal: true

FactoryBot.define do
  factory :verification do
    lead
    account { lead.account }
    consensus_policy { nil }
    status { :pending }
    verdict { :unrated }
    score { 0 }
    reason_codes { [] }
    policy_snapshot { {} }
    credits_charged { 0 }
  end
end
