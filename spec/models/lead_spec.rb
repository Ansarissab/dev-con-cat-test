# frozen_string_literal: true

require "rails_helper"

RSpec.describe Lead, type: :model do
  subject(:lead) { build(:lead, account: account, pixel: pixel) }

  include_context "with tenant"


  it "is valid with valid attributes" do
    expect(lead).to be_valid
  end

  it "requires an email" do
    lead.email = nil

    expect(lead).not_to be_valid
    expect(lead.errors[:email]).to be_present
  end

  it "normalizes the email" do
    lead.email = "  Mixed@Example.COM "

    expect(lead.email).to eq("mixed@example.com")
  end

  it "normalizes the phone number" do
    lead.phone = "+1 (310) 555-0142"

    expect(lead.phone).to eq("+13105550142")
  end

  it "rejects an invalid phone number" do
    lead.phone = "not-a-phone"

    expect(lead).not_to be_valid
    expect(lead.errors[:phone]).to be_present
  end
end
