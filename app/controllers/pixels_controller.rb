# frozen_string_literal: true

class PixelsController < ApplicationController
  before_action :authenticate_user!

  def index
    authorize Pixel

    if current_user.super_admin?
      ActsAsTenant.without_tenant { load_pixels }
    else
      load_pixels
    end
  end

  def show
    @pixel = policy_scope(Pixel).find(params[:id])
    authorize @pixel
    ActsAsTenant.current_tenant = @pixel.account
    @lead_count = @pixel.leads.count
    @recent_leads = @pixel.leads.order(created_at: :desc).limit(5)
  end

  def new
    authorize Pixel
    @pixel = ActsAsTenant.without_tenant { Pixel.new }
    @accounts = Account.order(:company_name) if current_user.super_admin?
    prepare_layer_options(@pixel)
  end

  def create
    authorize Pixel
    account = target_account
    ActsAsTenant.current_tenant = account
    @pixel = account.pixels.new(pixel_params)

    if @pixel.save
      sync_layers(@pixel)
      redirect_to pixel_path(@pixel), notice: "Pixel created."
    else
      @accounts = Account.order(:company_name) if current_user.super_admin?
      prepare_layer_options(@pixel)
      render :new, status: :unprocessable_content
    end
  end

  def edit
    @pixel = policy_scope(Pixel).find(params[:id])
    authorize @pixel
    ActsAsTenant.current_tenant = @pixel.account
    prepare_layer_options(@pixel)
  end

  def update
    @pixel = policy_scope(Pixel).find(params[:id])
    authorize @pixel
    ActsAsTenant.current_tenant = @pixel.account

    if @pixel.update(pixel_params)
      sync_layers(@pixel)
      redirect_to pixel_path(@pixel), notice: "Pixel updated."
    else
      prepare_layer_options(@pixel)
      render :edit, status: :unprocessable_content
    end
  end

  private

  def not_found_redirect_path = pixels_path
  def not_found_message = "Pixel not found."

  def load_pixels
    @pagy, pixels = pagy(:offset, policy_scope(Pixel).includes(:account).order(:name), limit: 20)
    @pixels = pixels.to_a
  end

  def target_account
    return current_user.account unless current_user.super_admin?

    Account.find(params.require(:pixel).fetch(:account_id))
  end

  def pixel_params
    params.require(:pixel).permit(:name, :allowed_domains_text, :active)
  end

  def prepare_layer_options(pixel)
    @layers = Layer.active.order(:name)

    if current_user.super_admin? && pixel.new_record?
      @account_layer_ids = ActsAsTenant.without_tenant do
        AccountLayer.enabled.pluck(:account_id, :layer_id)
                      .group_by(&:first)
                      .transform_values { |pairs| pairs.map(&:last) }
      end
      @available_layer_ids = @account_layer_ids.values.flatten.uniq
      @selected_layer_ids = selected_layer_ids
    else
      account = pixel.account || current_user.account
      account_layers = account ? account.account_layers.includes(:layer).index_by(&:layer_id) : {}
      @available_layer_ids = account_layers.select { |_id, entry| entry.enabled? }.keys

      @selected_layer_ids =
        if pixel.persisted? && pixel.pixel_layers.any?
          pixel.pixel_layers.enabled.pluck(:layer_id)
        else
          @available_layer_ids
        end
    end
  end

  def selected_layer_ids
    Array(params.dig(:pixel, :layer_ids)).reject(&:blank?).map(&:to_i)
  end

  def sync_layers(pixel)
    return unless params.dig(:pixel, :layer_ids)

    selected = selected_layer_ids
    pixel.account.account_layers.enabled.includes(:layer).find_each do |entry|
      pixel.pixel_layers.find_or_initialize_by(layer: entry.layer)
            .update!(enabled: selected.include?(entry.layer_id))
    end
  end
end
