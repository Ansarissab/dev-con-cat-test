# frozen_string_literal: true

FactoryBot.define do
  factory :credit_transaction do
    account
    lead { nil }
    verification { nil }
    kind { :charge }
    amount { -1 }
    balance_after { 100 }
    description { "Verification charge" }
  end
end
