# frozen_string_literal: true

module Layers
  class BlacklistAlliance < Base
    private

    def evaluate
      case payload["status"]
      when "clean"
        Outcome.passed("No litigator match.", payload)
      when "suspected"
        Outcome.warning("Suspected litigator pattern, not confirmed.", payload)
      when "litigator"
        Outcome.failed("Confirmed TCPA litigator.", payload)
      else
        Outcome.unavailable("Blacklist Alliance returned no usable status.", payload)
      end
    end
  end
end
