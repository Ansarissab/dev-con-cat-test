# frozen_string_literal: true

require "rails_helper"

RSpec.describe ConsensusPolicy, type: :model do
  include_context "with tenant"

  it "merges the defaults into the stored config" do
    policy = build(:consensus_policy, account: account, config: { "thresholds" => { "accept" => 90 } })

    expect(policy.merged_config.dig("thresholds", "accept")).to eq(90)
    expect(policy.merged_config.dig("thresholds", "review")).to eq(40)
  end

  it "rejects negative weights" do
    policy = build(:consensus_policy, account: account,
                                      config: { "weights" => { "anura" => -1 } })

    expect(policy).not_to be_valid
    expect(policy.errors[:config]).to be_present
  end

  it "rejects inverted thresholds" do
    policy = build(:consensus_policy, account: account,
                                      config: { "thresholds" => { "accept" => 20, "review" => 80 } })

    expect(policy).not_to be_valid
  end

  it "rejects an unknown fail mode" do
    policy = build(:consensus_policy, account: account,
                                      config: { "fail_modes" => { "anura" => "maybe" } })

    expect(policy).not_to be_valid
  end
end
