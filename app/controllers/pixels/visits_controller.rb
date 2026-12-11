# frozen_string_literal: true

module Pixels
  class VisitsController < BaseController
    def create
      visit = Visits::Capture.new(
        pixel: pixel,
        session_id: params.require(:session_id),
        page_url: params[:page_url],
        referrer: params[:referrer],
        user_agent: request.user_agent,
        ip_address: request.remote_ip,
        started_at: parsed_time(params[:started_at])
      ).call

      render json: { session_id: visit.session_id }, status: :accepted
    end
  end
end
