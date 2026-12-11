# frozen_string_literal: true

FactoryBot.define do
  factory :crm_record do
    account
    sequence(:external_id) { |n| "CRM-#{n}" }
    first_name { "Existing" }
    last_name { "Customer" }
    sequence(:email) { |n| "existing#{n}@example.com" }
    sequence(:phone) { |n| format("+1310555%04d", n) }
    recorded_at { Time.current }
  end
end
