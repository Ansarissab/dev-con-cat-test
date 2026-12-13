# frozen_string_literal: true

module Pixels
  class BaseController < ActionController::API
    include ErrorHandling

    before_action :set_pixel
    before_action :verify_origin
    rate_limit to: 120, within: 1.minute, only: :create

    private

    attr_reader :pixel

    def set_pixel
      @pixel = ActsAsTenant.without_tenant do
        ::Pixel.find_by(public_id: params[:pixel_id])
      end

      return render_error(:not_found, "Pixel not found.") unless @pixel
      return render_error(:forbidden, "Pixel is inactive.") unless @pixel.active?

      ActsAsTenant.current_tenant = @pixel.account
    end

    def verify_origin
      return if allowed_origin?

      render_error(:forbidden, "Origin is not allowed for this pixel.")
    end

    def allowed_origin?
      return true if pixel.allowed_domains.blank?

      host = origin_host
      return false if host.blank?
      return true if pixel.allowed_domains.include?(host)
      return true if Rails.env.development? && %w[localhost 127.0.0.1 ::1].include?(host)

      false
    end

    def origin_host
      origin = request.origin.presence || request.referer.presence
      return request.host if origin.blank?

      URI.parse(origin).host
    rescue URI::InvalidURIError
      nil
    end

    def parsed_time(value)
      Time.zone.parse(value.to_s) if value.present?
    rescue ArgumentError
      nil
    end
  end
end
