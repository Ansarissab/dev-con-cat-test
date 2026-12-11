# frozen_string_literal: true

module Sse
  class ActivityEvent
    OUTCOME_VERDICTS = {
      "passed" => "pass",
      "warning" => "warn",
      "failed" => "fail",
      "skipped" => "skip"
    }.freeze

    VERDICTS = {
      "accept" => "ACCEPT",
      "review" => "REVIEW",
      "reject" => "REJECT"
    }.freeze

    def self.call(activity)
      new(activity).call
    end

    def initialize(activity)
      @activity = activity
    end

    def call
      event, data = format_event

      "id: #{@activity.id}\nevent: #{event}\ndata: #{JSON.generate(data)}\n\n"
    end

    private

    def format_event
      case @activity.kind
      when "layer_result"
        [ "layer_result", layer_data ]
      when "verdict"
        [ "final_verdict", verdict_data ]
      else
        [ "activity", { kind: @activity.kind, message: @activity.message } ]
      end
    end

    def layer_data
      payload = @activity.payload

      {
        layer: payload["layer_key"],
        verdict: OUTCOME_VERDICTS.fetch(payload["outcome"], "info"),
        detail: payload["detail"]
      }
    end

    def verdict_data
      payload = @activity.payload

      {
        verdict: VERDICTS.fetch(payload["verdict"], "REVIEW"),
        score: payload["score"].to_f / 100,
        reasons: payload["reason_codes"] || []
      }
    end
  end
end
