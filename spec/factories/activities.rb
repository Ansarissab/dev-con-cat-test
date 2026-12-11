# frozen_string_literal: true

FactoryBot.define do
  factory :activity do
    account
    lead { nil }
    verification { nil }
    kind { "lead_received" }
    message { "Lead received" }
    payload { {} }
    occurred_at { Time.current }
  end
end
