# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Activities", type: :request do
  let(:account_a) { create(:account) }
  let(:account_b) { create(:account) }
  let(:user_a) { create(:user, account: account_a) }
  let(:super_admin) { create(:user, :super_admin) }

  before do
    ActsAsTenant.with_tenant(account_a) do
      create(:activity, account: account_a, message: "Own account event")
    end
    ActsAsTenant.with_tenant(account_b) do
      create(:activity, account: account_b, message: "Foreign account event")
    end
  end

  it "shows only the current account's activity" do
    sign_in user_a

    get activities_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Own account event")
    expect(response.body).not_to include("Foreign account event")
  end

  it "shows every account to a super admin" do
    sign_in super_admin

    get activities_path

    expect(response.body).to include("Own account event")
    expect(response.body).to include("Foreign account event")
  end
end
