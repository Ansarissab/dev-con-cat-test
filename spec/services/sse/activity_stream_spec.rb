# frozen_string_literal: true

require "rails_helper"

RSpec.describe Sse::ActivityStream do
  include_context "with tenant"

  let(:lead) { create(:lead, account: account, pixel: pixel) }
  let(:verification) { create(:verification, lead: lead, status: :completed) }
  let(:stream) { StringIO.new }

  before do
    create(:activity, account: account, lead: lead, verification: verification,
                      kind: "layer_result",
                      payload: { "layer_key" => "anura", "outcome" => "passed", "detail" => "ok" })
    create(:activity, account: account, lead: lead, verification: verification,
                      kind: "verdict",
                      payload: { "verdict" => "accept", "score" => "100.0", "reason_codes" => [] })
  end

  it "writes pending events and stops when the verification is finished" do
    described_class.new(stream: stream, lead: lead, last_event_id: 0).call

    expect(stream.string).to include("event: layer_result")
    expect(stream.string).to include("event: final_verdict")
  end

  it "replays from the last event id" do
    first_activity = lead.activities.order(:id).first

    described_class.new(stream: stream, lead: lead, last_event_id: first_activity.id).call

    expect(stream.string).not_to include("event: layer_result")
    expect(stream.string).to include("event: final_verdict")
  end
end
