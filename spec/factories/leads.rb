# frozen_string_literal: true

FactoryBot.define do
  factory :lead do
    pixel
    account { pixel.account }
    visit { nil }
    sequence(:first_name) { |n| "First#{n}" }
    sequence(:last_name) { |n| "Last#{n}" }
    sequence(:email) { |n| "lead#{n}@example.com" }
    sequence(:phone) { |n| format("+1310555%04d", n) }
    ip_address { "76.14.201.33" }
    user_agent { "Mozilla/5.0" }
    landing_page_url { "https://example.com/quote" }
    campaign { "test-campaign" }
    form_dwell_ms { 30_000 }
    captured_at { Time.current }
    submitted_at { Time.current }
  end
end
