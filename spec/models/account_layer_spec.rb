# frozen_string_literal: true

require "rails_helper"

RSpec.describe AccountLayer, type: :model do
  include_context "with tenant"

  it "disables matching pixel layers when the account layer is disabled" do
    layer = create(:layer)
    account_layer = create(:account_layer, account: account, layer: layer, enabled: true)
    pixel = create(:pixel, account: account)
    pixel_layer = create(:pixel_layer, pixel: pixel, layer: layer, enabled: true)

    account_layer.update!(enabled: false)

    expect(pixel_layer.reload.enabled).to be(false)
  end
end
