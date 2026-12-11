# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Admin layers", type: :request do
  let(:super_admin) { create(:user, :super_admin) }
  let(:account_admin) { create(:user, :account_admin, account: create(:account)) }
  let(:layer) { create(:layer, key: "anura", credit_cost: 2) }

  it "lists layers for a super admin" do
    layer
    sign_in super_admin

    get admin_layers_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("anura")
  end

  it "updates the credit cost" do
    sign_in super_admin

    patch admin_layer_path(layer), params: { layer: { credit_cost: 7 } }

    expect(response).to redirect_to(admin_layers_path)
    expect(layer.reload.credit_cost).to eq(7)
  end

  it "blocks a non super admin" do
    sign_in account_admin

    get admin_layers_path

    expect(response).to have_http_status(:redirect)
  end
end
