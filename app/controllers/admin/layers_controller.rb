# frozen_string_literal: true

module Admin
  class LayersController < ApplicationController
    before_action :authenticate_user!

    def index
      authorize Layer
      @pagy, @layers = pagy(:offset, Layer.order(:name), limit: 20)
    end

    def edit
      @layer = Layer.find(params[:id])
      authorize @layer
    end

    def update
      @layer = Layer.find(params[:id])
      authorize @layer

      if @layer.update(layer_params)
        redirect_to admin_layers_path, notice: "Layer updated."
      else
        render :edit, status: :unprocessable_content
      end
    end

    private

    def not_found_redirect_path = admin_layers_path
    def not_found_message = "Layer not found."

    def layer_params
      params.require(:layer).permit(:name, :credit_cost, :active)
    end
  end
end
