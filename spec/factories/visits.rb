# frozen_string_literal: true

FactoryBot.define do
  factory :visit do
    pixel
    account { pixel.account }
    sequence(:session_id) { |n| "sess_#{n}" }
    page_url { "https://example.com/quote" }
    started_at { Time.current }
  end
end
