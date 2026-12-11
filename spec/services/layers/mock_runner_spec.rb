# frozen_string_literal: true

require "rails_helper"

RSpec.describe Layers::MockRunner do
  include_context "with tenant"

  subject(:results) { described_class.new(lead).call }

  let(:lead) { create(:lead, account: account, pixel: pixel, external_id: "L-1001") }

  before do
    anura = create(:layer, key: "anura")
    trustedform = create(:layer, key: "trustedform")
    voice = create(:layer, key: "voice")
    dnc = create(:layer, key: "dnc")

    create(:account_layer, account: account, layer: anura)
    create(:account_layer, account: account, layer: trustedform)
    create(:account_layer, account: account, layer: voice)
    create(:account_layer, account: account, layer: dnc, enabled: false)
  end

  it "returns a result for every configured layer" do
    expect(results.keys).to match_array(%w[anura dnc trustedform voice])
  end

  it "evaluates enabled layers from the provider fixtures" do
    expect(results["anura"].outcome).to eq(:passed)
    expect(results["trustedform"].outcome).to eq(:passed)
  end

  it "marks a layer with no sample as not applicable" do
    expect(results["voice"].state).to eq(:not_applicable)
  end

  it "marks a disabled layer as not enabled" do
    expect(results["dnc"].state).to eq(:not_enabled)
  end
end
