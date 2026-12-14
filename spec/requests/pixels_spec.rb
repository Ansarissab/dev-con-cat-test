# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Pixels", type: :request do
  let(:account_a) { create(:account) }
  let(:account_b) { create(:account) }
  let(:admin_a) { create(:user, :account_admin, account: account_a) }
  let(:member_a) { create(:user, account: account_a) }
  let(:super_admin) { create(:user, :super_admin) }

  def create_pixel(account, name: "Pixel")
    ActsAsTenant.with_tenant(account) { create(:pixel, account: account, name: name) }
  end

  it "lists the account's pixels" do
    own = create_pixel(account_a)
    foreign = create_pixel(account_b)
    sign_in admin_a

    get pixels_path

    expect(response.body).to include(own.public_id)
    expect(response.body).not_to include(foreign.public_id)
  end

  it "shows the snippet on the pixel page" do
    pixel = create_pixel(account_a)
    sign_in member_a

    get pixel_path(pixel)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("data-pixel-id")
    expect(response.body).to include("data-endpoint")
  end

  it "redirects when another account's pixel is requested" do
    foreign = create_pixel(account_b)
    sign_in admin_a

    get pixel_path(foreign)

    expect(response).to redirect_to(pixels_path)
    follow_redirect!
    expect(response.body).to include("Pixel not found.")
  end

  it "lets an account admin create a pixel" do
    sign_in admin_a

    expect {
      post pixels_path, params: { pixel: { name: "Quote pixel", allowed_domains_text: "example.com" } }
    }.to change { ActsAsTenant.with_tenant(account_a) { Pixel.count } }.by(1)

    expect(response).to have_http_status(:redirect)
  end

  it "renders the new pixel form for an account admin" do
    sign_in admin_a

    get new_pixel_path

    expect(response).to have_http_status(:ok)
  end

  it "renders the new pixel form for a super admin" do
    sign_in super_admin

    get new_pixel_path

    expect(response).to have_http_status(:ok)
  end

  it "saves the selected detection layers on a pixel" do
    anura = create(:layer, key: "anura")
    email = create(:layer, key: "email_validation")
    ActsAsTenant.with_tenant(account_a) do
      create(:account_layer, account: account_a, layer: anura)
      create(:account_layer, account: account_a, layer: email)
    end

    sign_in admin_a
    post pixels_path, params: {
      pixel: { name: "Layer pixel", allowed_domains_text: "example.com",
               layer_ids: [ "", anura.id.to_s ] }
    }

    pixel = ActsAsTenant.with_tenant(account_a) { Pixel.find_by!(name: "Layer pixel") }
    expect(pixel.enabled_layer_keys).to contain_exactly("anura")
  end

  it "forbids a member from creating a pixel" do
    sign_in member_a

    get new_pixel_path

    expect(response).to have_http_status(:redirect)
  end

  it "lets an account admin update a pixel" do
    pixel = create_pixel(account_a)
    sign_in admin_a

    patch pixel_path(pixel),
          params: { pixel: { name: "Renamed pixel", allowed_domains_text: "new.example.com",
                             active: "0" } }

    expect(response).to redirect_to(pixel_path(pixel))
    pixel.reload
    expect(pixel.name).to eq("Renamed pixel")
    expect(pixel.allowed_domains).to eq([ "new.example.com" ])
    expect(pixel.active).to be(false)
  end

  it "forbids a member from editing a pixel" do
    pixel = create_pixel(account_a)
    sign_in member_a

    get edit_pixel_path(pixel)

    expect(response).to have_http_status(:redirect)
  end

  it "redirects the edit page for another account's pixel" do
    foreign = create_pixel(account_b)
    sign_in admin_a

    get edit_pixel_path(foreign)

    expect(response).to redirect_to(pixels_path)
  end

  it "lets a super admin list every pixel" do
    pixel_a = create_pixel(account_a)
    pixel_b = create_pixel(account_b)
    sign_in super_admin

    get pixels_path

    expect(response.body).to include(pixel_a.public_id)
    expect(response.body).to include(pixel_b.public_id)
  end
end
