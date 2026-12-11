# frozen_string_literal: true

require "rails_helper"

RSpec.describe Verification, type: :model do
  include_context "with tenant"

  let(:lead) { create(:lead, account: account, pixel: pixel) }
  let(:verification) { create(:verification, lead: lead) }

  it "starts pending and unrated" do
    expect(verification).to be_pending
    expect(verification.verdict).to eq("unrated")
  end

  it "rejects a score above 100" do
    verification.score = 101

    expect(verification).not_to be_valid
  end

  it "keeps layer results scoped to the verification" do
    create(:layer_result, verification: verification, layer_key: "anura")

    expect {
      create(:layer_result, verification: verification, layer_key: "anura")
    }.to raise_error(ActiveRecord::RecordInvalid)
  end
end
