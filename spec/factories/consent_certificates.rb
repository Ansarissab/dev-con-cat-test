# frozen_string_literal: true

FactoryBot.define do
  factory :consent_certificate do
    verification
    lead { verification.lead }
    account { verification.account }
    sequence(:serial_number) { |n| "CERT-#{n}" }
    payload { { "lead_id" => lead.id, "verification_id" => verification.id } }
    digest { ConsentCertificate.digest_for(payload) }
    issued_at { Time.current }
    status { :issued }
  end
end
