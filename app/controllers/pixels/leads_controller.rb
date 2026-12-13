# frozen_string_literal: true

module Pixels
  class LeadsController < BaseController
    include ActionController::Live

    rate_limit to: 30, within: 1.minute, only: :activity

    FIELD_KEYS = %i[
      first_name last_name email phone consent campaign landing_page_url
      trusted_form_cert_url
    ].freeze

    def create
      lead = Leads::Ingest.new(
        pixel: pixel,
        fields: permitted_fields,
        session_id: params[:session_id],
        form_dwell_ms: params[:form_dwell_ms].to_i,
        submitted_at: parsed_time(params[:submitted_at]),
        ip_address: request.remote_ip,
        user_agent: request.user_agent
      ).call

      render json: { lead_token: lead.public_id }, status: :created
    end

    def activity
      lead = pixel.leads.find_by!(public_id: params[:id])
      prepare_stream

      Sse::ActivityStream.new(
        stream: response.stream,
        lead: lead,
        last_event_id: request.headers["Last-Event-ID"].to_i
      ).call
    rescue IOError, ActionController::Live::ClientDisconnected
      nil
    ensure
      close_stream
    end

    private

    def permitted_fields
      params.permit(fields: FIELD_KEYS).fetch(:fields, {})
    end

    def prepare_stream
      response.headers["Content-Type"] = "text/event-stream"
      response.headers["Cache-Control"] = "no-cache"
      response.headers["X-Accel-Buffering"] = "no"
    end

    def close_stream
      response.stream.close
    rescue IOError
      nil
    end
  end
end
