# frozen_string_literal: true

module Leads
  class Ingest
    def initialize(pixel:, fields:, session_id: nil, form_dwell_ms: 0, submitted_at: nil,
                   ip_address: nil, user_agent: nil)
      @pixel = pixel
      @fields = fields
      @session_id = session_id
      @form_dwell_ms = form_dwell_ms
      @submitted_at = submitted_at
      @ip_address = ip_address
      @user_agent = user_agent
    end

    def call
      visit = @pixel.visits.find_by(session_id: @session_id)
      submitted_at = @submitted_at || Time.current
      consent = ActiveModel::Type::Boolean.new.cast(@fields[:consent]) || false

      lead = @pixel.leads.create!(
        account: @pixel.account,
        visit: visit,
        first_name: @fields[:first_name],
        last_name: @fields[:last_name],
        email: @fields[:email],
        phone: @fields[:phone],
        ip_address: @ip_address,
        user_agent: @user_agent,
        landing_page_url: @fields[:landing_page_url].presence || visit&.page_url,
        campaign: @fields[:campaign],
        trusted_form_cert_url: @fields[:trusted_form_cert_url],
        form_dwell_ms: @form_dwell_ms,
        captured_at: submitted_at,
        submitted_at: submitted_at,
        consent_given: consent,
        consent_at: consent ? submitted_at : nil,
        status: :received
      )

      VerificationJob.perform_later(lead.id)
      record_activity(lead)
      lead
    end

    private

    def record_activity(lead)
      Activity.record!(
        account: @pixel.account,
        lead: lead,
        kind: "lead_received",
        message: "Lead received from pixel #{@pixel.public_id}",
        payload: { email: lead.email, phone: lead.phone },
        initiator: "pixel",
        result: "info"
      )
    end
  end
end
