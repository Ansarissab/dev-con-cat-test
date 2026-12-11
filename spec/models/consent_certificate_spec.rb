# frozen_string_literal: true

require "rails_helper"

RSpec.describe ConsentCertificate, type: :model do
  include_context "with tenant"

  let(:lead) { create(:lead, account: account, pixel: pixel) }
  let(:verification) { create(:verification, lead: lead) }
  let(:certificate) { create(:consent_certificate, verification: verification) }

  it "verifies its own digest" do
    expect(certificate).to be_verified
  end

  it "detects tampering with the payload" do
    certificate.payload["tampered"] = true

    expect(certificate).not_to be_verified
  end

  it "is immutable after creation" do
    expect {
      certificate.update!(status: :revoked)
    }.to raise_error(ActiveRecord::ReadOnlyRecord)
  end
end
