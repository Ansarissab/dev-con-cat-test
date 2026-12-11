# frozen_string_literal: true

module NormalizesPhone
  extend ActiveSupport::Concern

  included do
    normalizes :phone, with: ->(phone) { NormalizesPhone.call(phone) }
  end

  def self.call(value)
    digits = value.to_s.gsub(/\D/, "")
    return nil if digits.empty?

    value.to_s.strip.start_with?("+") ? "+#{digits}" : digits
  end
end
