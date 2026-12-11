# frozen_string_literal: true

module Layers
  class Trustedform < Base
    private

    def evaluate
      status = payload["status"]

      if status == "verified" && !matches_lead?
        return Outcome.failed("TrustedForm certificate does not match the lead contact.", payload)
      end

      if status == "verified" && expired?
        return Outcome.failed("TrustedForm certificate expired.", payload)
      end

      case status
      when "verified"
        Outcome.passed("TrustedForm certificate verified.", payload)
      when "mismatch"
        Outcome.failed("TrustedForm certificate does not match this lead.", payload)
      when "expired"
        Outcome.failed("TrustedForm certificate expired.", payload)
      when "not_found"
        if lead && !lead.consent_given
          Outcome.failed("No consent recorded and no TrustedForm certificate.", payload)
        else
          Outcome.warning("TrustedForm certificate not found.", payload)
        end
      else
        Outcome.unavailable("TrustedForm returned no usable status.", payload)
      end
    end

    def matches_lead?
      return true unless lead

      payload["matches_phone"] != false && payload["matches_email"] != false
    end

    def expired?
      return false if payload["expires_at"].blank?

      Time.zone.parse(payload["expires_at"].to_s) < Time.current
    rescue ArgumentError
      false
    end
  end
end
