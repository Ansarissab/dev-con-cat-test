# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Pixel leads", type: :request do
  include_context "with tenant"

  let(:pixel) { create(:pixel, account: account, allowed_domains: [ "example.com" ]) }
  let!(:visit) do
    create(:visit, account: account, pixel: pixel, session_id: "sess_1",
                   page_url: "https://example.com/quote")
  end

  let(:fields) do
    { first_name: "Maria", last_name: "Gonzalez",
      email: "maria@example.com", phone: "+13105550142" }
  end

  def submit(fields_override = {})
    post "/pixel/leads",
         params: { pixel_id: pixel.public_id, session_id: visit.session_id,
                   submitted_at: Time.current.iso8601, form_dwell_ms: 1200,
                   fields: fields.merge(fields_override) },
         headers: { "Origin" => "https://example.com" },
         as: :json
  end

  it "creates a lead and enqueues verification" do
    expect { submit }.to have_enqueued_job(VerificationJob)
    expect(response).to have_http_status(:created)
    expect(response.parsed_body["lead_token"]).to be_present
  end

  it "stores the consent flag from the form" do
    submit(consent: "1")

    lead = ActsAsTenant.with_tenant(account) { Lead.order(:id).last }
    expect(lead.consent_given).to be(true)
    expect(lead.consent_at).to be_present
  end

  it "returns validation errors with a 422" do
    submit(email: "")

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.parsed_body.dig("error", "details")).to include("Email can't be blank")
  end
end
