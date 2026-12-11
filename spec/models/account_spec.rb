# frozen_string_literal: true

require "rails_helper"

RSpec.describe Account, type: :model do
  subject(:account) { build(:account) }

  it "is valid with valid attributes" do
    expect(account).to be_valid
  end

  it "requires a company name" do
    account.company_name = nil

    expect(account).not_to be_valid
    expect(account.errors[:company_name]).to be_present
  end

  it "requires a unique external id" do
    create(:account, external_id: "acct_duplicate")
    account.external_id = "acct_duplicate"

    expect(account).not_to be_valid
    expect(account.errors[:external_id]).to be_present
  end

  it "rejects negative credit values" do
    account.credits_remaining = -1

    expect(account).not_to be_valid
    expect(account.errors[:credits_remaining]).to be_present
  end
end
