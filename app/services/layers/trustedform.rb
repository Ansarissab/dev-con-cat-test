# frozen_string_literal: true

module Layers
  class Trustedform < Base
    private

    def evaluate
      case payload["status"]
      when "verified"
        Outcome.passed("TrustedForm certificate verified.", payload)
      when "mismatch"
        Outcome.failed("TrustedForm certificate does not match this lead.", payload)
      when "expired"
        Outcome.failed("TrustedForm certificate expired.", payload)
      when "not_found"
        Outcome.warning("TrustedForm certificate not found.", payload)
      else
        Outcome.unavailable("TrustedForm returned no usable status.", payload)
      end
    end
  end
end
