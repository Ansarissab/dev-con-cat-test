# frozen_string_literal: true

FactoryBot.define do
  factory :pixel_layer do
    pixel
    layer
    enabled { true }
  end
end
