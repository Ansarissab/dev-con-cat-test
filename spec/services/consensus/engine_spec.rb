# frozen_string_literal: true

require "rails_helper"

RSpec.describe Consensus::Engine do
  subject(:engine) { described_class.new(policy) }

  let(:policy) do
    instance_double(ConsensusPolicy,
                    merged_config: ConsensusPolicy::DEFAULT_CONFIG.deep_merge(config))
  end
  let(:config) { {} }

  def result(layer_key, state: :succeeded, outcome: :passed)
    LayerResult.new(layer_key: layer_key, state: state, outcome: outcome, weight: 0, points: 0)
  end

  it "accepts when every enabled layer agrees" do
    decision = engine.call([ result("anura"), result("trustedform"), result("dnc") ])

    expect(decision).to be_accepted
    expect(decision.score).to eq(100.0)
    expect(decision.hard_stop).to be(false)
  end

  it "rejects on a hard stop even when everything else passes" do
    decision = engine.call([
      result("anura"),
      result("blacklist_alliance", outcome: :failed),
      result("trustedform")
    ])

    expect(decision).to be_rejected
    expect(decision.hard_stop).to be(true)
    expect(decision.score).to eq(0.0)
    expect(decision.reason_codes).to include("hard_stop:blacklist_alliance")
  end

  it "caps a high score at review when a non hard stop layer fails" do
    decision = engine.call([
      result("trustedform"),
      result("dnc"),
      result("enrichment", outcome: :failed)
    ])

    expect(decision).to be_review
    expect(decision.hard_stop).to be(false)
  end

  it "allows accept when the warning is configured as non blocking" do
    decision = engine.call([
      result("anura"),
      result("trustedform"),
      result("duplicate_detection", outcome: :warning)
    ])

    expect(decision).to be_accepted
    expect(decision.reason_codes).to include("warning:duplicate_detection")
  end

  it "caps a high score at review when a layer warns" do
    decision = engine.call([
      result("anura"),
      result("trustedform"),
      result("vpn_proxy", outcome: :warning)
    ])

    expect(decision).to be_review
    expect(decision.reason_codes).to include("warning:vpn_proxy")
  end

  it "fails closed when an errored layer is configured closed" do
    decision = engine.call([
      result("anura"),
      result("trustedform", state: :errored, outcome: :unknown)
    ])

    expect(decision).to be_review
    expect(decision.reason_codes).to include("fail_closed:trustedform")
  end

  it "never rejects only because a required layer is missing" do
    decision = engine.call([ result("trustedform", state: :errored, outcome: :unknown) ])

    expect(decision).to be_review
    expect(decision.score).to eq(0.0)
  end

  it "fails open when an errored layer is configured open" do
    decision = engine.call([
      result("anura"),
      result("enrichment", state: :unavailable, outcome: :unknown)
    ])

    expect(decision).to be_accepted
    expect(decision.reason_codes).to include("fail_open:enrichment")
  end

  it "keeps a hard-stop layer fail closed even when the policy says open" do
    policy = instance_double(ConsensusPolicy,
                             merged_config: ConsensusPolicy::DEFAULT_CONFIG.deep_merge(
                               "fail_modes" => { "trustedform" => "open" }
                             ))
    decision = described_class.new(policy).call([
      result("anura"),
      result("trustedform", state: :errored, outcome: :unknown)
    ])

    expect(decision).to be_review
    expect(decision.reason_codes).to include("fail_closed:trustedform")
  end

  it "blocks accept when a layer returns an unknown outcome" do
    decision = engine.call([
      result("anura"),
      result("trustedform"),
      result("enrichment", outcome: :unknown)
    ])

    expect(decision).to be_review
    expect(decision.reason_codes).to include("unknown:enrichment")
  end

  it "ignores layers that are not enabled or not applicable" do
    decision = engine.call([
      result("anura"),
      result("voice", state: :not_applicable, outcome: :skipped),
      result("email_validation", state: :not_enabled, outcome: :skipped)
    ])

    expect(decision).to be_accepted
    expect(decision.score).to eq(100.0)
  end

  it "asks for review when nothing applicable ran" do
    decision = engine.call([ result("voice", state: :not_applicable, outcome: :skipped) ])

    expect(decision).to be_review
    expect(decision.reason_codes).to include("no_applicable_layers")
  end

  it "rejects a low score without a hard stop" do
    decision = engine.call([ result("enrichment", outcome: :failed) ])

    expect(decision).to be_rejected
    expect(decision.hard_stop).to be(false)
  end

  context "with a custom policy" do
    let(:config) do
      {
        "weights" => { "anura" => 1 },
        "thresholds" => { "accept" => 95, "review" => 90 }
      }
    end

    it "uses the account thresholds and weights" do
      decision = engine.call([ result("anura") ])

      expect(decision.score).to eq(100.0)
      expect(decision).to be_accepted
    end
  end

  context "when a warning is configured as a hard stop" do
    let(:config) { { "hard_stop_warnings" => [ "blacklist_alliance" ] } }

    it "rejects and zeroes the score" do
      decision = engine.call([
        result("trustedform"),
        result("blacklist_alliance", outcome: :warning)
      ])

      expect(decision).to be_rejected
      expect(decision.score).to eq(0.0)
      expect(decision.hard_stop).to be(true)
    end
  end
end
