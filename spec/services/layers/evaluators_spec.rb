# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Layer evaluators" do
  def evaluate(klass, provider, lead_id, payload_overrides = {})
    payload = MockData.provider(provider).fetch(lead_id).merge(payload_overrides)
    klass.new(lead: nil, payload: payload).call
  end

  def expect_outcome(klass, provider, lead_id, expected)
    expect(evaluate(klass, provider, lead_id).outcome).to eq(expected)
  end

  describe Layers::VpnProxy do
    it "passes a clean residential lead" do
      expect_outcome(described_class, "vpn_proxy", "L-1001", :passed)
    end

    it "warns on the VPN mask lead" do
      outcome = evaluate(described_class, "vpn_proxy", "L-1003")

      expect(outcome.outcome).to eq(:warning)
      expect(outcome.detail).to include("VPN")
    end

    it "passes when risk is missing but no signals exist" do
      outcome = evaluate(described_class, "vpn_proxy", "L-1001", { "risk" => nil })

      expect(outcome.outcome).to eq(:passed)
    end

    it "warns on medium risk without other signals" do
      outcome = evaluate(described_class, "vpn_proxy", "L-1007")

      expect(outcome.outcome).to eq(:warning)
      expect(outcome.detail).to include("medium")
    end
  end

  describe Layers::Anura do
    it "passes good human traffic" do
      expect_outcome(described_class, "anura", "L-1001", :passed)
    end

    it "fails bot traffic" do
      expect_outcome(described_class, "anura", "L-1002", :failed)
    end

    it "warns on suspect traffic" do
      expect_outcome(described_class, "anura", "L-1003", :warning)
    end

    it "fails a fraud-farm cluster" do
      expect_outcome(described_class, "anura", "L-1009", :failed)
    end
  end

  describe Layers::Trustedform do
    it "passes a verified certificate" do
      expect_outcome(described_class, "trustedform", "L-1001", :passed)
    end

    it "fails a mismatched certificate" do
      expect_outcome(described_class, "trustedform", "L-1010", :failed)
    end

    it "fails when the certificate page does not match the lead" do
      account = create(:account)
      lead = ActsAsTenant.with_tenant(account) do
        pixel = create(:pixel, account: account)
        create(:lead, account: account, pixel: pixel,
                      landing_page_url: "https://solar-savings.example.com/quote")
      end
      payload = MockData.provider("trustedform").fetch("L-1001")
                      .merge("page_url" => "https://other.example.com/quote")

      outcome = described_class.new(lead: lead, payload: payload).call

      expect(outcome.outcome).to eq(:failed)
    end

    it "ignores an unparseable expiry date" do
      outcome = evaluate(described_class, "trustedform", "L-1001", { "expires_at" => "not-a-date" })

      expect(outcome.outcome).to eq(:passed)
    end

    it "fails when the certificate has no consent language" do
      payload = MockData.provider("trustedform").fetch("L-1001")
                      .merge("consent_language_present" => false)

      outcome = described_class.new(lead: nil, payload: payload).call

      expect(outcome.outcome).to eq(:failed)
    end
  end

  describe Layers::BlacklistAlliance do
    it "passes a clean lead" do
      expect_outcome(described_class, "blacklist_alliance", "L-1001", :passed)
    end

    it "fails a confirmed litigator" do
      expect_outcome(described_class, "blacklist_alliance", "L-1005", :failed)
    end

    it "warns on a suspected litigator" do
      expect_outcome(described_class, "blacklist_alliance", "L-1011", :warning)
    end
  end

  describe Layers::Dnc do
    it "passes a callable lead" do
      expect_outcome(described_class, "dnc", "L-1001", :passed)
    end

    it "fails a DNC listed lead" do
      expect_outcome(described_class, "dnc", "L-1006", :failed)
    end
  end

  describe Layers::PhoneValidation do
    it "passes unanimous providers" do
      expect_outcome(described_class, "phone_validation", "L-1001", :passed)
    end

    it "warns when providers disagree" do
      expect_outcome(described_class, "phone_validation", "L-1007", :warning)
    end

    it "warns on an all-VoIP consensus" do
      expect_outcome(described_class, "phone_validation", "L-1009", :warning)
    end
  end

  describe Layers::EmailValidation do
    it "passes deliverable email" do
      expect_outcome(described_class, "email_validation", "L-1001", :passed)
    end

    it "warns when both providers say undeliverable" do
      expect_outcome(described_class, "email_validation", "L-1008", :warning)
    end

    it "warns on a high fraud score" do
      payload = MockData.provider("email_validation").fetch("L-1001").deep_dup
      payload["providers"]["zerobounce"]["fraud_score"] = 85

      outcome = described_class.new(lead: nil, payload: payload).call

      expect(outcome.outcome).to eq(:warning)
      expect(outcome.detail).to include("85")
    end
  end

  describe Layers::Enrichment do
    it "passes agreeing sources" do
      expect_outcome(described_class, "enrichment", "L-1001", :passed)
    end

    it "warns when sources disagree" do
      expect_outcome(described_class, "enrichment", "L-1011", :warning)
    end
  end

  describe Layers::Voice do
    it "is not applicable without a sample" do
      outcome = evaluate(described_class, "voice", "L-1001")

      expect(outcome.state).to eq(:not_applicable)
      expect(outcome.outcome).to eq(:skipped)
    end

    it "fails a reused voice actor" do
      expect_outcome(described_class, "voice", "L-1009", :failed)
    end
  end

  describe Layers::DuplicateDetection do
    subject(:outcome) { described_class.new(lead: nil, payload: { "records" => records }).call }

    let(:records) { [] }

    it { is_expected.to have_attributes(outcome: :passed) }

    context "with an exact match" do
      let(:records) { [ { "crm_id" => "ME-1", "phone_match" => true, "email_match" => true } ] }

      it { is_expected.to have_attributes(outcome: :failed) }
    end

    context "with a soft match" do
      let(:records) { [ { "crm_id" => "AI-1", "phone_match" => true, "email_match" => false } ] }

      it { is_expected.to have_attributes(outcome: :warning) }
    end
  end
end
