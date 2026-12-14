# frozen_string_literal: true

module NormalizesContact
  extend ActiveSupport::Concern

  included do
    normalizes :email, with: ->(email) { email.strip.downcase }
    normalizes :phone, with: ->(phone) { NormalizesContact.normalize_phone(phone) }
  end

  def self.normalize_phone(value)
    digits = value.to_s.gsub(/\D/, "")
    return nil if digits.empty?

    value.to_s.strip.start_with?("+") ? "+#{digits}" : digits
  end
end
