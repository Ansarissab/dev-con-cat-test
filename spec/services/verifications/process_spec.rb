# frozen_string_literal: true

require "rails_helper"

RSpec.describe Verifications::Process do
  subject(:verification) { described_class.new(lead).call }

  include_context "with tenant"


  let(:lead) { create(:lead, account: account, pixel: pixel, external_id: external_id) }
  let(:external_id) { "L-1001" }

  before do
    %w[anura trustedform dnc duplicate_detection].each do |key|
      layer = create(:layer, key: key, credit_cost: 1)
      create(:account_layer, account: account, layer: layer)
    end
  end

  it "processes the lead, persists results and issues a certificate" do
    expect(verification).to be_completed
    expect(verification).to be_accept
    expect(verification.layer_results.count).to eq(4)
    expect(verification.consent_certificate).to be_present
    expect(verification.consent_certificate).to be_verified
    expect(lead.reload).to be_completed
  end

  it "charges the actual layer cost" do
    expect { verification }.to change { account.reload.credits_remaining }.by(-4)
    expect(verification.credits_charged).to eq(4)
  end

  it "records the activity trail" do
    expect { verification }.to change(Activity, :count).by(7)
  end

  context "with an exact CRM duplicate" do
    let(:external_id) { "L-1004" }

    before do
      create(:crm_record, account: account, email: lead.email, phone: lead.phone)
    end

    it "rejects on the duplicate hard stop" do
      expect(verification).to be_reject
      expect(verification.score).to eq(0)
      expect(verification.reason_codes).to include("hard_stop:duplicate_detection")
    end

    it "does not charge the buyer for the duplicate" do
      expect { verification }.not_to change { account.reload.credits_remaining }
      expect(verification.credits_charged).to eq(0)
    end
  end

  context "when the account is canceled" do
    before { account.update!(status: :canceled) }

    it "places the run on hold without charging" do
      expect(verification).to be_on_hold
      expect(verification.credits_charged).to eq(0)
      expect(verification.credit_transactions).to be_empty
      expect(lead.reload).to be_on_hold
    end
  end

  context "when the account has no credits" do
    before { account.update!(credits_remaining: 0) }

    it "blocks the run without charging or issuing a certificate" do
      expect(verification).to be_on_hold
      expect(verification.consent_certificate).to be_nil
      expect(verification.credits_charged).to eq(0)
      expect(lead.reload).to be_on_hold
      expect(verification.credit_transactions).to be_empty
    end
  end
end
