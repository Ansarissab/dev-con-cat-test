# frozen_string_literal: true

module HandlesNotFound
  extend ActiveSupport::Concern

  included do
    rescue_from ActiveRecord::RecordNotFound, with: :redirect_after_not_found
  end

  private

  def redirect_after_not_found
    redirect_to not_found_redirect_path, alert: not_found_message
  end

  def not_found_redirect_path
    authenticated_root_path
  end

  def not_found_message
    "We could not find that record."
  end
end
