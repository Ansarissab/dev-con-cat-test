# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Consent certificates", type: :request do
  let(:account_a) { create(:account) }
  let(:account_b) { create(:account) }
  let(:user_a) { create(:user, account: account_a) }
  let(:user_b) { create(:user, account: account_b) }
  let(:super_admin) { create(:user, :super_admin) }

  def create_certificate(account)
    ActsAsTenant.with_tenant(account) do
      pixel = create(:pixel, account: account)
      lead = create(:lead, account: account, pixel: pixel)
      verification = create(:verification, lead: lead)
      create(:consent_certificate, verification: verification)
    end
  end

  it "shows a certificate inside the account" do
    certificate = create_certificate(account_a)
    sign_in user_a

    get consent_certificate_path(certificate)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include(certificate.serial_number)
  end

  it "hides a certificate from another account" do
    certificate = create_certificate(account_b)
    sign_in user_a

    get consent_certificate_path(certificate)

    expect(response).to have_http_status(:not_found)
  end

  it "shows any certificate to a super admin" do
    certificate = create_certificate(account_b)
    sign_in super_admin

    get consent_certificate_path(certificate)

    expect(response).to have_http_status(:ok)
  end
end
