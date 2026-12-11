# frozen_string_literal: true

FactoryBot.define do
  factory :pixel do
    account
    sequence(:name) { |n| "Pixel #{n}" }
    allowed_domains { [ "example.com" ] }
    active { true }
  end
end
