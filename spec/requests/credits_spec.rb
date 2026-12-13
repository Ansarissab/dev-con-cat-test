# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Credits", type: :request do
  let(:account) { create(:account, credits_remaining: 500) }
  let(:user) { create(:user, :account_admin, account: account) }
  let(:other_account) { create(:account) }

  it "shows only the current account's credit history" do
    ActsAsTenant.with_tenant(account) do
      create(:credit_transaction, account: account, description: "Layer charge")
    end
    ActsAsTenant.with_tenant(other_account) do
      create(:credit_transaction, account: other_account, description: "Other account charge")
    end
    sign_in user

    get credits_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Layer charge")
    expect(response.body).not_to include("Other account charge")
  end

  it "blocks a member" do
    sign_in create(:user, account: account)

    get credits_path

    expect(response).to redirect_to(authenticated_root_path)
  end

  it "redirects a super admin to the accounts overview" do
    sign_in create(:user, :super_admin)

    get credits_path

    expect(response).to redirect_to(admin_accounts_path)
  end
end
