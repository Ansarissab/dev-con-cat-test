# frozen_string_literal: true

FactoryBot.define do
  factory :layer_result do
    verification
    layer { nil }
    sequence(:layer_key) { |n| "layer_#{n}" }
    state { :succeeded }
    outcome { :passed }
    weight { 10 }
    points { 10 }
    raw_payload { {} }
  end
end
