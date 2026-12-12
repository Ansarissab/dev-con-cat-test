# frozen_string_literal: true

require "rails_helper"

RSpec.describe PixelLayer, type: :model do
  include_context "with tenant"

  let(:layer) { create(:layer) }
  let(:pixel) { create(:pixel, account: account) }

  it "requires the layer to be enabled on the account" do
    pixel_layer = build(:pixel_layer, pixel: pixel, layer: layer)

    expect(pixel_layer).not_to be_valid
    expect(pixel_layer.errors[:layer]).to be_present
  end

  it "is valid when the account has the layer enabled" do
    create(:account_layer, account: account, layer: layer)

    expect(build(:pixel_layer, pixel: pixel, layer: layer)).to be_valid
  end
end
