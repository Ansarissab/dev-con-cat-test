# frozen_string_literal: true

module Layers
  class Voice < Base
    private

    def evaluate
      return Outcome.not_applicable("No voice sample for this lead.", payload) unless payload["has_sample"]

      case payload["verdict"]
      when "human_unique"
        Outcome.passed("Unique human voice.", payload)
      when "human_reused_actor"
        Outcome.failed("Voice actor reused across multiple leads.", payload)
      when "synthetic"
        Outcome.failed("Synthetic voice detected.", payload)
      else
        Outcome.unavailable("Voice sample could not be scored.", payload)
      end
    end
  end
end
