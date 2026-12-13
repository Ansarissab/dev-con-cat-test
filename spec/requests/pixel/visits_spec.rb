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

  it "rejects an inactive pixel" do
    inactive = create(:pixel, account: account, active: false)

    post "/pixel/visit",
         params: { pixel_id: inactive.public_id, session_id: "sess_1" },
         headers: { "Origin" => "https://example.com" },
         as: :json

    expect(response).to have_http_status(:forbidden)
    expect(response.parsed_body.dig("error", "code")).to eq("forbidden")
  end

  it "rejects a session id reused on another pixel" do
    other_account = create(:account)
    other_pixel = ActsAsTenant.with_tenant(other_account) do
      create(:pixel, account: other_account, allowed_domains: [ "example.com" ])
    end

    post "/pixel/visit",
         params: { pixel_id: pixel.public_id, session_id: "shared_session" },
         headers: { "Origin" => "https://example.com" },
         as: :json

    post "/pixel/visit",
         params: { pixel_id: other_pixel.public_id, session_id: "shared_session" },
         headers: { "Origin" => "https://example.com" },
         as: :json

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.parsed_body.dig("error", "details")).to include("Session has already been taken")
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
