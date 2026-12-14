# frozen_string_literal: true

class ApplicationController < ActionController::Base
  include Pundit::Authorization
  include Pagy::Method
  include HandlesNotFound

  allow_browser versions: :modern
  stale_when_importmap_changes

  set_current_tenant_through_filter
  before_action :set_current_tenant

  rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized

  private

  def set_current_tenant
    return if current_user.nil? || current_user.super_admin?

    ActsAsTenant.current_tenant = current_user.account
  end

  def after_sign_in_path_for(resource)
    stored_location_for(resource) || authenticated_root_path
  end

  def user_not_authorized
    redirect_back fallback_location: root_path, alert: "You are not allowed to do that."
  end

  def as_super_admin(&block)
    return yield unless current_user&.super_admin?

    ActsAsTenant.without_tenant(&block)
  end

  def find_authorized(scope, id = params[:id])
    record = policy_scope(scope).find(id)
    authorize record
    record
  end

  def paginate(scope, limit: 20)
    pagy, records = pagy(:offset, scope, limit: limit)
    [ pagy, records.to_a ]
  end
end
