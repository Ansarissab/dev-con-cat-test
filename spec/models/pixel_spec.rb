# frozen_string_literal: true

require "rails_helper"

RSpec.describe Pixel, type: :model do
  include_context "with tenant"

  it "generates a public id" do
    pixel = create(:pixel, account: account)

    expect(pixel.public_id).to start_with("px_")
  end

  it "builds the embed snippet for an endpoint" do
    pixel = create(:pixel, account: account)

    snippet = pixel.snippet(endpoint: "https://app.example")

    expect(snippet).to include("https://app.example/super-pixel.js")
    expect(snippet).to include(%(data-pixel-id="#{pixel.public_id}"))
    expect(snippet).to include(%(data-endpoint="https://app.example/pixel"))
  end

  it "parses and normalizes the allowed domains text" do
    pixel = build(:pixel, account: account)
    pixel.allowed_domains_text = " Example.COM ,, solar.example.com "

    expect(pixel.allowed_domains).to eq(%w[example.com solar.example.com])
  end

  it "requires at least one allowed domain" do
    pixel = build(:pixel, account: account)
    pixel.allowed_domains_text = ""

    expect(pixel).not_to be_valid
    expect(pixel.errors[:allowed_domains]).to be_present
  end

  it "rejects an invalid allowed domain" do
    pixel = build(:pixel, account: account)
    pixel.allowed_domains_text = "not a host"

    expect(pixel).not_to be_valid
    expect(pixel.errors[:allowed_domains]).to be_present
  end
end
