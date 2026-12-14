# frozen_string_literal: true

module ErrorHandling
  extend ActiveSupport::Concern

  included do
    rescue_from ActiveRecord::RecordNotFound, with: :render_not_found
    rescue_from ActiveRecord::RecordInvalid, with: :render_unprocessable
    rescue_from ActiveRecord::RecordNotUnique, with: :render_conflict
    rescue_from ActionController::ParameterMissing, with: :render_bad_request
    rescue_from ActionController::BadRequest, with: :render_bad_request
    rescue_from ActionController::TooManyRequests, with: :render_too_many_requests
    rescue_from Pundit::NotAuthorizedError, with: :render_forbidden
  end

  private

  def render_not_found(exception)
    render_error(:not_found, "Resource not found.", exception)
  end

  def render_unprocessable(exception)
    render_error(:unprocessable_content, "Validation failed.", exception,
                 details: exception.record.errors.full_messages)
  end

  def render_conflict(exception)
    render_error(:conflict, "That record already exists.", exception)
  end

  def render_bad_request(exception)
    render_error(:bad_request, exception.message, exception)
  end

  def render_too_many_requests(exception)
    render_error(:too_many_requests, "Too many requests. Please slow down.", exception)
  end

  def render_forbidden(exception)
    render_error(:forbidden, "You are not allowed to do that.", exception)
  end

  def render_error(status, message, exception = nil, details: nil)
    Rails.logger.warn("#{exception.class}: #{exception.message}") if exception

    payload = { error: { code: status.to_s, message: message } }
    payload[:error][:details] = details if details.present?

    render json: payload, status: status
  end
end
