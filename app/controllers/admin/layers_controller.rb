# frozen_string_literal: true

module Admin
  class LayersController < AuthenticatedController
    def index
      authorize Layer
      @pagy, @layers = paginate(Layer.order(:name))
    end

    def edit
      @layer = find_authorized(Layer)
    end

    def update
      @layer = find_authorized(Layer)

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
