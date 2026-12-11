# frozen_string_literal: true

module Layers
  class Enrichment < Base
    private

    def evaluate
      audience = payload["audiencelabs"] || {}
      bytemine = payload["bytemine"] || {}

      if agreement?(audience, bytemine)
        Outcome.passed("Both enrichment sources agree and match the lead.", payload)
      else
        Outcome.warning("Enrichment sources disagree or could not both match.", payload)
      end
    end

    def agreement?(audience, bytemine)
      audience["matched"] && bytemine["matched"] &&
        audience["match_to_lead"] && bytemine["match_to_lead"] &&
        audience["address"] == bytemine["address"] &&
        audience["age_band"] == bytemine["age_band"]
    end
  end
end
