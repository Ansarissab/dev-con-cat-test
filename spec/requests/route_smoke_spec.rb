# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Route smoke matrix", type: :request do
  let(:account) { create(:account) }
  let(:other_account) { create(:account) }
  let(:member) { create(:user, account: account) }
  let(:account_admin) { create(:user, :account_admin, account: account) }
  let(:super_admin) { create(:user, :super_admin) }
  let(:pixel) { create_pixel_for(account) }
  let(:lead) { create_lead_for(account, pixel: pixel) }
  let(:certificate) { create_certificate_for(account) }
  let(:layer) { create(:layer) }

  def expect_status(path, allowed)
    get path
    expect(allowed).to include(response.status), "#{path} returned #{response.status}"
  end

  it "serves the public pages" do
    expect_status(root_path, [ 200 ])
    expect_status(demo_path, [ 200 ])
    expect_status(new_user_session_path, [ 200 ])
    expect_status(new_user_password_path, [ 200 ])
    expect_status(new_user_confirmation_path, [ 200 ])
    expect_status(rails_health_check_path, [ 200 ])
    expect_status(verify_certificate_path("0" * 64), [ 404 ])
  end

  it "redirects guests away from authenticated pages" do
    [
      leads_path, lead_path(lead), pixels_path, pixel_path(pixel), new_pixel_path,
      credits_path, activities_path, consent_certificate_path(certificate),
      admin_accounts_path, admin_layers_path
    ].each { |path| expect_status(path, [ 302 ]) }
  end

  it "lets a member read shared account pages" do
    sign_in member

    expect_status(leads_path, [ 200 ])
    expect_status(lead_path(lead), [ 200 ])
    expect_status(pixels_path, [ 200 ])
    expect_status(pixel_path(pixel), [ 200 ])
    expect_status(activities_path, [ 200 ])
    expect_status(consent_certificate_path(certificate), [ 200 ])
    expect_status(credits_path, [ 302 ])
    expect_status(new_pixel_path, [ 302 ])
    expect_status(admin_accounts_path, [ 302 ])
  end

  it "lets an account admin manage pixels and see credits" do
    sign_in account_admin

    expect_status(credits_path, [ 200 ])
    expect_status(new_pixel_path, [ 200 ])
    expect_status(edit_pixel_path(pixel), [ 200 ])
    expect_status(admin_accounts_path, [ 302 ])
    expect_status(admin_layers_path, [ 302 ])
  end

  it "lets a super admin reach the platform pages" do
    sign_in super_admin

    expect_status(admin_accounts_path, [ 200 ])
    expect_status(new_admin_account_path, [ 200 ])
    expect_status(admin_account_path(account), [ 200 ])
    expect_status(edit_admin_account_path(account), [ 200 ])
    expect_status(admin_layers_path, [ 200 ])
    expect_status(edit_admin_layer_path(layer), [ 200 ])
    expect_status(leads_path, [ 200 ])
    expect_status(pixels_path, [ 200 ])
    expect_status(activities_path, [ 200 ])
    expect_status(credits_path, [ 302 ])
    expect_status(sidekiq_web_path, [ 200, 302 ])
  end

  it "redirects missing records with a notice" do
    sign_in member

    expect_status(lead_path(999_999), [ 302 ])
    expect_status(pixel_path(999_999), [ 302 ])
    expect_status(consent_certificate_path(999_999), [ 302 ])
  end

  it "returns proper errors on the public pixel endpoints" do
    post pixel_visit_path, params: {}, as: :json
    expect(response).to have_http_status(:not_found)

    post pixel_leads_path, params: {}, as: :json
    expect(response).to have_http_status(:not_found)

    get activity_pixel_lead_path("L-missing", pixel_id: pixel.public_id),
        headers: { "Origin" => "https://example.com" }
    expect(response).to have_http_status(:not_found)
  end
end
