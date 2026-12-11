# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Certificate verifications", type: :request do
  let(:account) { create(:account) }

  def create_certificate
    ActsAsTenant.with_tenant(account) do
      pixel = create(:pixel, account: account)
      lead = create(:lead, account: account, pixel: pixel)
      verification = create(:verification, lead: lead)
      create(:consent_certificate, verification: verification)
    end
  end

  it "verifies a certificate by digest" do
    certificate = create_certificate

    get verify_certificate_path(certificate.digest)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Certificate verified")
    expect(response.body).to include(certificate.serial_number)
  end

  it "returns a JSON result" do
    certificate = create_certificate

    get verify_certificate_path(certificate.digest, format: :json)

    body = response.parsed_body
    expect(body["valid"]).to be(true)
    expect(body["serial_number"]).to eq(certificate.serial_number)
  end

  it "fails verification when the payload was changed" do
    certificate = create_certificate
    certificate.update_column(:payload, certificate.payload.merge("tampered" => true))

    get verify_certificate_path(certificate.digest)

    expect(response.body).to include("Certificate not verified")
  end

  it "returns 404 for an unknown digest" do
    get verify_certificate_path("0" * 64)

    expect(response).to have_http_status(:not_found)
  end
end
