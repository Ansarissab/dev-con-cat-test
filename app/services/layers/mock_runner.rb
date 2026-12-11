# frozen_string_literal: true

module Layers
  class MockRunner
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
      @lead.account.account_layers.includes(:layer).order("layers.key").each_with_object({}) do |entry, memo|
        memo[entry.layer.key] =
          if entry.enabled?
            evaluate(entry.layer)
          else
            Outcome.new(state: :not_enabled, outcome: :skipped,
                        detail: "Not enabled for this account.", raw_payload: {})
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
      return duplicate_payload if layer_key == "duplicate_detection"

      MockData.provider(layer_key)[lead.external_id]
    end

    def duplicate_payload
      records = CrmRecord.where("phone = :phone OR email = :email",
                                phone: lead.phone, email: lead.email)

      {
        "records" => records.map do |record|
          {
            "crm_id" => record.external_id,
            "phone_match" => record.phone == lead.phone,
            "email_match" => record.email == lead.email
          }
        end
      }
    end
  end
end
