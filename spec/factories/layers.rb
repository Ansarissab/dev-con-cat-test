# frozen_string_literal: true

FactoryBot.define do
  factory :layer do
    sequence(:key) { |n| "layer_#{n}" }
    sequence(:name) { |n| "Layer #{n}" }
    credit_cost { 1 }
    active { true }
  end
end
