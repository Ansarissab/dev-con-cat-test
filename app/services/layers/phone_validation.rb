# frozen_string_literal: true

module Layers
  class PhoneValidation < Base
    private

    def evaluate
      providers = payload["providers"] || {}
      return Outcome.unavailable("No phone providers returned data.", payload) if providers.empty?

      valid_count = providers.count { |_name, result| result["valid"] }
      line_types = providers.values.filter_map { |result| result["line_type"] }.uniq

      if valid_count.zero?
        Outcome.failed("All phone providers say the number is invalid.", payload)
      elsif valid_count == providers.size && line_types.size == 1 && line_types.first != "voip"
        Outcome.passed("All providers agree: valid #{line_types.first}.", payload)
      else
        Outcome.warning(
          "Phone providers disagree: #{valid_count}/#{providers.size} valid, " \
          "line types #{line_types.join('/')}.",
          payload
        )
      end
    end
  end
end
