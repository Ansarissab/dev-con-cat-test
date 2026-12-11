# frozen_string_literal: true

require "rails_helper"

RSpec.describe User, type: :model do
  it "is valid with an account and the member role" do
    expect(build(:user)).to be_valid
  end

  it "allows a super admin without an account" do
    expect(build(:user, :super_admin)).to be_valid
  end

  it "requires an account for non super admins" do
    user = build(:user, account: nil)

    expect(user).not_to be_valid
    expect(user.errors[:account]).to be_present
  end

  it "exposes the role helpers" do
    expect(build(:user, :account_admin)).to be_account_admin
    expect(build(:user, :super_admin)).to be_super_admin
  end
end
