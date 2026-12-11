# frozen_string_literal: true

module Layers
  class Anura < Base
    private

    def evaluate
      return Outcome.failed("Anura: fraud-farm signals (#{rule_list}).", payload) if fraud_farm?

      case payload["result"]
      when "good"
        Outcome.passed("Anura: human traffic.", payload)
      when "suspect"
        Outcome.warning("Anura: suspect (#{rule_list}).", payload)
      when "bad"
        Outcome.failed("Anura: bad traffic (#{rule_list}).", payload)
      else
        Outcome.unavailable("Anura returned no usable result.", payload)
      end
    end

    def fraud_farm?
      payload["invalid_traffic_type"] == "human_fraud_farm" ||
        Array(payload["rule_ids"]).include?("FRAUD_FARM_CLUSTER")
    end

    def rule_list
      Array(payload["rule_ids"]).join(", ").presence || "no rule ids"
    end
  end
end
