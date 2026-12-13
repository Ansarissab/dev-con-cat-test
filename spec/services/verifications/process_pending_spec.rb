# frozen_string_literal: true

require "rails_helper"

RSpec.describe Verifications::ProcessPending do
  include_context "with tenant"

  it "processes only leads without a verification" do
    pending_lead = create(:lead, account: account, pixel: pixel)
    verified_lead = create(:lead, account: account, pixel: pixel)
    create(:verification, lead: verified_lead)

    expect { described_class.new.call }.to change { Verification.unscoped.count }.by(1)

    expect(Verification.unscoped.where(lead_id: pending_lead.id)).to exist
    expect(Verification.unscoped.where(lead_id: verified_lead.id).count).to eq(1)
  end
end
