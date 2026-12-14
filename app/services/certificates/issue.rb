# frozen_string_literal: true

module Certificates
  class Issue
    def initialize(verification)
      @verification = verification
      @lead = verification.lead
      @account = verification.account
    end

    def call
      return @verification.consent_certificate if @verification.consent_certificate

      issued_at = Time.current
      payload = build_payload(issued_at)

      @account.consent_certificates.create!(
        lead: @lead,
        verification: @verification,
        serial_number: "CERT-#{SecureRandom.uuid.upcase}",
        digest: ConsentCertificate.digest_for(payload),
        payload: payload,
        issued_at: issued_at,
        status: :issued
      )
    end

    private

    def build_payload(issued_at)
      {
        "version" => 1,
        "issued_at" => issued_at.iso8601,
        "account" => {
          "id" => @account.id,
          "public_id" => @account.public_id,
          "external_id" => @account.external_id,
          "company_name" => @account.company_name
        },
        "lead" => {
          "id" => @lead.id,
          "public_id" => @lead.public_id,
          "external_id" => @lead.external_id,
          "first_name" => @lead.first_name,
          "last_name" => @lead.last_name,
          "email" => @lead.email,
          "phone" => @lead.phone,
          "pixel_public_id" => @lead.pixel&.public_id,
          "visit_id" => @lead.visit_id,
          "ip_address" => @lead.ip_address&.to_s,
          "user_agent" => @lead.user_agent,
          "landing_page_url" => @lead.landing_page_url,
          "trusted_form_cert_url" => @lead.trusted_form_cert_url,
          "consent_given" => @lead.consent_given,
          "consent_at" => @lead.consent_at&.iso8601,
          "captured_at" => @lead.captured_at&.iso8601
        },
        "verification" => {
          "id" => @verification.id,
          "verdict" => @verification.verdict,
          "score" => @verification.score.to_s,
          "reason_codes" => @verification.reason_codes,
          "summary" => @verification.summary,
          "completed_at" => @verification.completed_at&.iso8601,
          "policy_snapshot" => @verification.policy_snapshot
        },
        "layers" => @verification.layer_results.includes(:layer).order(:id).map do |result|
          {
            "layer_key" => result.layer_key,
            "layer_name" => result.layer&.name || result.layer_key.humanize,
            "state" => result.state,
            "outcome" => result.outcome,
            "weight" => result.weight.to_s,
            "points" => result.points.to_s,
            "detail" => result.detail,
            "raw_payload" => result.raw_payload
          }
        end
      }
    end
  end
end
