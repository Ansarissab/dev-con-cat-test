# frozen_string_literal: true

FactoryBot.define do
  factory :consensus_policy do
    account
    sequence(:name) { |n| "Policy #{n}" }
    config { {} }
    active { true }
  end
end
