# frozen_string_literal: true

module Layers
  class MockRunner
    DUPLICATE_WINDOW = 30.days

    EVALUATORS = {
      "vpn_proxy" => VpnProxy,
      "anura" => Anura,
      "trustedform" => Trustedform,
      "blacklist_alliance" => BlacklistAlliance,
      "dnc" => Dnc,
      "phone_validation" => PhoneValidation,
      "email_validation" => EmailValidation,
      "enrichment" => Enrichment,
      "duplicate_detection" => DuplicateDetection,
      "voice" => Voice
    }.freeze

    def initialize(lead)
      @lead = lead
    end

    def call
      enabled_keys = @lead.pixel.enabled_layer_keys

      @lead.account.account_layers.includes(:layer).order("layers.key").each_with_object({}) do |entry, memo|
        memo[entry.layer.key] =
          if entry.layer.active? && entry.enabled? && enabled_keys.include?(entry.layer.key)
            evaluate(entry.layer)
          else
            Outcome.new(state: :not_enabled, outcome: :skipped,
                        detail: "Not enabled for this pixel.", raw_payload: {})
          end
      end
    end

    private

    attr_reader :lead

    def evaluate(layer)
      evaluator = EVALUATORS.fetch(layer.key)
      evaluator.new(lead: lead, payload: payload_for(layer.key)).call
    rescue KeyError
      Outcome.unavailable("No evaluator for #{layer.key}.")
    end

    def payload_for(layer_key)
      case layer_key
      when "duplicate_detection"
        duplicate_payload
      when "vpn_proxy"
        vpn_payload
      when "trustedform"
        trustedform_payload
      else
        MockData.provider(layer_key)[MockData.lead_key(lead)]
      end
    end

    def trustedform_payload
      fixture = MockData.provider("trustedform")[MockData.lead_key(lead)]
      return fixture if fixture

      {
        "status" => lead.trusted_form_cert_url.present? ? "verified" : "not_found",
        "matches_phone" => true,
        "matches_email" => true,
        "page_url" => lead.landing_page_url,
        "consent_language_present" => lead.consent_given
      }
    end

    def vpn_payload
      payload = MockData.provider("vpn_proxy")[MockData.lead_key(lead)] || {}
      return {} if payload.empty?
      return payload unless lead.visit && lead.ip_address.present?

      payload.merge(
        "site_visit_ip_matches_submit_ip" =>
          lead.visit.ip_address.to_s == lead.ip_address.to_s
      )
    end

    def duplicate_payload
      { "records" => crm_matches + prior_lead_matches }
    end

    def crm_matches
      CrmRecord.where("phone = :phone OR email = :email",
                      phone: lead.phone, email: lead.email).map do |record|
        {
          "crm_id" => record.public_id,
          "phone_match" => record.phone == lead.phone,
          "email_match" => record.email == lead.email,
          "source" => "crm"
        }
      end
    end

    def prior_lead_matches
      Lead.where("leads.submitted_at < :at AND leads.submitted_at >= :from",
                 at: lead.submitted_at, from: lead.submitted_at - DUPLICATE_WINDOW)
          .where("phone = :phone OR email = :email", phone: lead.phone, email: lead.email)
          .map do |prior|
        {
          "crm_id" => prior.public_id,
          "phone_match" => prior.phone == lead.phone,
          "email_match" => prior.email == lead.email,
          "source" => "lead"
        }
      end
    end
  end
end
