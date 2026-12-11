# frozen_string_literal: true

require "rails_helper"

RSpec.describe Sse::ActivityEvent do
  def event_for(kind, payload = {}, message: nil)
    activity = instance_double(Activity, id: 1, kind: kind, payload: payload, message: message)
    described_class.call(activity)
  end

  it "formats a layer result for the landing page" do
    output = event_for("layer_result", { "layer_key" => "anura", "outcome" => "passed",
                                         "detail" => "human traffic" })

    expect(output).to include("event: layer_result")
    expect(output).to include('"verdict":"pass"')
  end

  it "formats a final verdict" do
    output = event_for("verdict", { "verdict" => "accept", "score" => "100.0",
                                    "reason_codes" => [] })

    expect(output).to include("event: final_verdict")
    expect(output).to include('"verdict":"ACCEPT"')
    expect(output).to include('"score":1.0')
  end

  it "formats any other activity as a generic event" do
    output = event_for("lead_received", message: "Lead received")

    expect(output).to include("event: activity")
    expect(output).to include("Lead received")
  end
end
