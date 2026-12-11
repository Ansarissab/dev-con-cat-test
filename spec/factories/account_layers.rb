# frozen_string_literal: true

FactoryBot.define do
  factory :account_layer do
    account
    layer
    enabled { true }
  end
end
