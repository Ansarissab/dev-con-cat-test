# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Leads", type: :request do
  let(:account_a) { create(:account) }
  let(:account_b) { create(:account) }
  let(:user_a) { create(:user, account: account_a) }
  let(:super_admin) { create(:user, :super_admin) }

  def create_lead(account)
    ActsAsTenant.with_tenant(account) do
      pixel = create(:pixel, account: account)
      create(:lead, account: account, pixel: pixel)
    end
  end

  it "requires sign in" do
    get leads_path

    expect(response).to redirect_to(new_user_session_path)
  end

  it "lists only the user's account leads" do
    own = create_lead(account_a)
    foreign = create_lead(account_b)
    sign_in user_a

    get leads_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include(own.email)
    expect(response.body).not_to include(foreign.email)
  end

  it "redirects when another account's lead is requested" do
    foreign = create_lead(account_b)
    sign_in user_a

    get lead_path(foreign)

    expect(response).to redirect_to(leads_path)
    follow_redirect!
    expect(response.body).to include("Lead not found.")
  end

  it "redirects when the lead id is invalid" do
    sign_in user_a

    get lead_path(999_999)

    expect(response).to redirect_to(leads_path)
  end

  it "filters pending leads that have no verification yet" do
    lead = create_lead(account_a)
    sign_in user_a

    get leads_path(verdict: "pending")

    expect(response.body).to include(lead.email)
  end

  it "filters by a stored verdict" do
    accepted = create_lead(account_a)
    rejected = create_lead(account_a)
    ActsAsTenant.with_tenant(account_a) do
      create(:verification, lead: accepted, verdict: :accept)
      create(:verification, lead: rejected, verdict: :reject)
    end
    sign_in user_a

    get leads_path(verdict: "accept")

    expect(response.body).to include(accepted.email)
    expect(response.body).not_to include(rejected.email)
  end

  it "renders pagination when there are multiple pages" do
    ActsAsTenant.with_tenant(account_a) do
      pixel = create(:pixel, account: account_a)
      create_list(:lead, 21, account: account_a, pixel: pixel)
    end
    sign_in user_a

    get leads_path

    expect(response.body).to include("Page 1 of 2")
    expect(response.body).to include("Next")
  end

  it "escapes the search value in pagination links" do
    ActsAsTenant.with_tenant(account_a) do
      pixel = create(:pixel, account: account_a)
      21.times do
        create(:lead, account: account_a, pixel: pixel,
                      email: "x<script>alert(1)</script>@example.com")
      end
    end
    sign_in user_a

    get leads_path(q: "<script>alert(1)</script>")

    expect(response.body).not_to include("<script>alert(1)</script>")
  end

  it "lets a super admin see every account" do
    lead_a = create_lead(account_a)
    lead_b = create_lead(account_b)
    sign_in super_admin

    get leads_path

    expect(response.body).to include(lead_a.email)
    expect(response.body).to include(lead_b.email)
  end
end
