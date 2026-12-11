# frozen_string_literal: true

module Layers
  class Dnc < Base
    private

    def evaluate
      if payload["dnc_status"] == "callable" && payload["callback_window_open"]
        Outcome.passed("Number callable and callback window open.", payload)
      else
        Outcome.failed(
          "Cannot legally call: #{payload['dnc_status']}, " \
          "callback window #{payload['callback_window_open'] ? 'open' : 'closed'}.",
          payload
        )
      end
    end
  end
end
