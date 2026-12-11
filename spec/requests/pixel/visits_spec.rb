# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Pixel visits", type: :request do
  include_context "with tenant"

  let(:pixel) { create(:pixel, account: account, allowed_domains: [ "example.com" ]) }

  it "records a visit for the pixel" do
    post "/pixel/visit",
         params: { pixel_id: pixel.public_id, session_id: "sess_1",
                   page_url: "https://example.com/quote", started_at: Time.current.iso8601 },
         headers: { "Origin" => "https://example.com" },
         as: :json

    expect(response).to have_http_status(:accepted)
    expect(ActsAsTenant.with_tenant(account) { Visit.count }).to eq(1)
  end

  it "rejects an unknown pixel" do
    post "/pixel/visit",
         params: { pixel_id: "px_missing", session_id: "sess_1" },
         headers: { "Origin" => "https://example.com" },
         as: :json

    expect(response).to have_http_status(:not_found)
    expect(response.parsed_body.dig("error", "code")).to eq("not_found")
  end

  it "rejects a foreign origin" do
    post "/pixel/visit",
         params: { pixel_id: pixel.public_id, session_id: "sess_1" },
         headers: { "Origin" => "https://evil.example" },
         as: :json

    expect(response).to have_http_status(:forbidden)
    expect(response.parsed_body.dig("error", "code")).to eq("forbidden")
  end
end
