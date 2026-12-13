# frozen_string_literal: true

module Layers
  class EmailValidation < Base
    private

    def evaluate
      providers = payload["providers"] || {}
      return Outcome.unavailable("No email providers returned data.", payload) if providers.empty?

      deliverable_count = providers.count { |_name, result| result["deliverable"] }
      disposable = providers.any? { |_name, result| result["disposable"] }
      max_fraud_score = providers.values.map { |result| result["fraud_score"].to_i }.max

      if deliverable_count == providers.size && !disposable && max_fraud_score < 70
        Outcome.passed("All email providers agree: deliverable.", payload)
      elsif deliverable_count.zero?
        Outcome.warning("All email providers agree: undeliverable.", payload)
      else
        Outcome.warning(
          "Email providers disagree or flagged risk (fraud score #{max_fraud_score}).",
          payload
        )
      end
    end
  end
end
