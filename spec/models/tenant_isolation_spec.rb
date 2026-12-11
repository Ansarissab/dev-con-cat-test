# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Tenant isolation" do
  let(:account_a) { create(:account) }
  let(:account_b) { create(:account) }

  it "only returns leads for the current tenant" do
    lead_a = ActsAsTenant.with_tenant(account_a) do
      create(:lead, account: account_a, pixel: create(:pixel, account: account_a))
    end

    ActsAsTenant.with_tenant(account_b) do
      create(:lead, account: account_b, pixel: create(:pixel, account: account_b))
    end

    ActsAsTenant.with_tenant(account_a) do
      expect(Lead.all).to contain_exactly(lead_a)
    end
  end

  it "raises when a tenant is required but not set" do
    expect {
      create(:lead)
    }.to raise_error(ActsAsTenant::Errors::NoTenantSet)
  end
end
