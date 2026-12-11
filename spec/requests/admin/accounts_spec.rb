# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Admin accounts", type: :request do
  let(:super_admin) { create(:user, :super_admin) }
  let(:account_admin) { create(:user, :account_admin, account: create(:account)) }

  it "shows every account to a super admin" do
    create(:account, company_name: "Alpha Leads")
    create(:account, company_name: "Beta Leads")
    sign_in super_admin

    get admin_accounts_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Alpha Leads")
    expect(response.body).to include("Beta Leads")
  end

  it "blocks a non super admin" do
    sign_in account_admin

    get admin_accounts_path

    expect(response).to have_http_status(:redirect)
  end

  it "creates an account with the selected layers" do
    anura = create(:layer, key: "anura")
    create(:layer, key: "email_validation")
    sign_in super_admin

    expect {
      post admin_accounts_path, params: {
        account: {
          company_name: "Gamma Leads", external_id: "acct_gamma", plan: "starter",
          status: "active", monthly_credit_allowance: 100, credits_used_this_cycle: 0,
          credits_remaining: 100, avg_daily_burn: 1,
          layer_ids: [ "", anura.id.to_s ]
        }
      }
    }.to change(Account, :count).by(1)

    account = Account.find_by!(external_id: "acct_gamma")
    expect(ActsAsTenant.with_tenant(account) { account.enabled_layer_keys })
      .to contain_exactly("anura")
  end

  it "updates the enabled layers of an account" do
    account = create(:account)
    anura = create(:layer, key: "anura")
    email = create(:layer, key: "email_validation")
    ActsAsTenant.with_tenant(account) do
      create(:account_layer, account: account, layer: anura)
      create(:account_layer, account: account, layer: email)
    end
    sign_in super_admin

    patch admin_account_path(account), params: { account: { layer_ids: [ "", email.id.to_s ] } }

    expect(ActsAsTenant.with_tenant(account) { account.enabled_layer_keys })
      .to contain_exactly("email_validation")
  end

  it "renders the new account form" do
    sign_in super_admin

    get new_admin_account_path

    expect(response).to have_http_status(:ok)
  end

  it "renders the edit account form" do
    account = create(:account)
    sign_in super_admin

    get edit_admin_account_path(account)

    expect(response).to have_http_status(:ok)
  end

  it "records a credit adjustment when the balance changes" do
    account = create(:account, credits_remaining: 100)
    sign_in super_admin

    expect {
      patch admin_account_path(account), params: { account: { credits_remaining: 150 } }
    }.to change {
      ActsAsTenant.with_tenant(account) { account.credit_transactions.adjustment.count }
    }.by(1)

    expect(account.reload.credits_remaining).to eq(150)
  end

  it "blocks a non super admin from creating accounts" do
    sign_in account_admin

    get new_admin_account_path

    expect(response).to have_http_status(:redirect)
  end

  it "shows one account with its users and credits" do
    account = create(:account, company_name: "Alpha Leads", credits_remaining: 1234)
    create(:user, account: account, name: "Dana Whitfield")
    sign_in super_admin

    get admin_account_path(account)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Alpha Leads")
    expect(response.body).to include("Dana Whitfield")
    expect(response.body).to include("1,234")
  end
end
