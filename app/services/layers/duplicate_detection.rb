# frozen_string_literal: true

module Layers
  class DuplicateDetection < Base
    private

    def evaluate
      records = Array(payload["records"])
      exact = records.find { |record| record["phone_match"] && record["email_match"] }
      soft = records.find { |record| record["phone_match"] || record["email_match"] }

      if exact
        Outcome.failed("Exact duplicate in CRM: #{exact['crm_id']}.", payload)
      elsif soft
        Outcome.warning("Possible duplicate in CRM: #{soft['crm_id']}.", payload)
      else
        Outcome.passed("No CRM match for this account.", payload)
      end
    end
  end
end
