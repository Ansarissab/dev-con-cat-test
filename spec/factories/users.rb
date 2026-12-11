# frozen_string_literal: true

FactoryBot.define do
  factory :user do
    sequence(:name) { |n| "User #{n}" }
    sequence(:email) { |n| "user#{n}@example.com" }
    password { "Password123!" }
    password_confirmation { "Password123!" }
    confirmed_at { Time.current }
    role { :member }
    association :account

    trait :account_admin do
      role { :account_admin }
    end

    trait :super_admin do
      role { :super_admin }
      account { nil }
    end
  end
end
