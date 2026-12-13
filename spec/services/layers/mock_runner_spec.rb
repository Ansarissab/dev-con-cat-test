# frozen_string_literal: true

require "rails_helper"

RSpec.describe Layers::MockRunner do
  subject(:results) { described_class.new(lead).call }

  include_context "with tenant"


  let(:lead) do
    create(:lead, account: account, pixel: pixel, external_id: "L-1001",
                  landing_page_url: MockData.lead_profile("L-1001").fetch("landing_page_url"))
  end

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

  context "with a previously received lead" do
    let(:shared_phone) { "+13105550999" }
    let(:shared_email) { "prior@example.com" }
    let(:lead) do
      create(:lead, account: account, pixel: pixel, external_id: "L-1001",
                    landing_page_url: MockData.lead_profile("L-1001").fetch("landing_page_url"),
                    phone: shared_phone, email: shared_email)
    end

    before do
      duplicate = create(:layer, key: "duplicate_detection")
      create(:account_layer, account: account, layer: duplicate)
      create(:lead, account: account, pixel: pixel, phone: shared_phone, email: shared_email,
                    submitted_at: lead.submitted_at - 1.day)
    end

    it "rejects the duplicate" do
      expect(results["duplicate_detection"].outcome).to eq(:failed)
    end
  end

  context "with an old lead sharing the same details" do
    let(:shared_phone) { "+13105550777" }
    let(:shared_email) { "old@example.com" }
    let(:lead) do
      create(:lead, account: account, pixel: pixel, external_id: "L-1001",
                    phone: shared_phone, email: shared_email)
    end

    before do
      duplicate = create(:layer, key: "duplicate_detection")
      create(:account_layer, account: account, layer: duplicate)
      create(:lead, account: account, pixel: pixel, phone: shared_phone, email: shared_email,
                    submitted_at: lead.submitted_at - 60.days)
    end

    it "does not treat it as a duplicate" do
      expect(results["duplicate_detection"].outcome).to eq(:passed)
    end
  end

  context "with a later lead sharing the same details" do
    let(:shared_phone) { "+13105550888" }
    let(:shared_email) { "later@example.com" }
    let(:lead) do
      create(:lead, account: account, pixel: pixel, external_id: "L-1001",
                    landing_page_url: MockData.lead_profile("L-1001").fetch("landing_page_url"),
                    phone: shared_phone, email: shared_email)
    end

    before do
      duplicate = create(:layer, key: "duplicate_detection")
      create(:account_layer, account: account, layer: duplicate)
      lead
      create(:lead, account: account, pixel: pixel, phone: shared_phone, email: shared_email,
                    submitted_at: lead.submitted_at + 1.hour)
    end

    it "does not treat it as a duplicate" do
      expect(results["duplicate_detection"].outcome).to eq(:passed)
    end
  end

  context "with a visit but no VPN provider data" do
    let(:visit) { create(:visit, account: account, pixel: pixel) }
    let(:lead) do
      create(:lead, account: account, pixel: pixel, visit: visit, external_id: nil,
                    email: "unknown@example.com", phone: "+19999999999")
    end

    before do
      vpn = create(:layer, key: "vpn_proxy")
      create(:account_layer, account: account, layer: vpn)
    end

    it "does not pass VPN just because the visit exists" do
      expect(results["vpn_proxy"].state).to eq(:unavailable)
    end
  end

  context "with no matching profile, no consent and no certificate" do
    let(:lead) do
      create(:lead, account: account, pixel: pixel, external_id: nil,
                    email: "unknown@example.com", phone: "+19999999999",
                    consent_given: false, trusted_form_cert_url: nil)
    end

    it "marks missing provider data as unavailable" do
      expect(results["anura"].state).to eq(:unavailable)
    end

    it "fails TrustedForm when there is no consent evidence" do
      expect(results["trustedform"].outcome).to eq(:failed)
    end
  end

  context "with a lead that has no external id" do
    let(:lead) do
      create(:lead, account: account, pixel: pixel, external_id: nil,
                    email: "maria.gonzalez@gmail.com", phone: "+13105550142")
    end

    it "matches the mock profile by email or phone" do
      expect(results["anura"].outcome).to eq(:passed)
    end
  end
end
