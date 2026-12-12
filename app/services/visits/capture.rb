# frozen_string_literal: true

module Visits
  class Capture
    def initialize(pixel:, session_id:, page_url: nil, referrer: nil, user_agent: nil,
                   ip_address: nil, started_at: nil)
      @pixel = pixel
      @session_id = session_id
      @page_url = page_url
      @referrer = referrer
      @user_agent = user_agent
      @ip_address = ip_address
      @started_at = started_at
    end

    def call
      visit = @pixel.visits.find_or_initialize_by(session_id: @session_id)
      visit.assign_attributes(
        account: @pixel.account,
        page_url: @page_url,
        referrer: @referrer,
        user_agent: @user_agent,
        ip_address: @ip_address,
        started_at: @started_at || Time.current
      )
      visit.save!

      record_activity(visit) if visit.previously_new_record?
      visit
    end

    private

    def record_activity(visit)
      Activity.record!(
        account: @pixel.account,
        kind: "session_started",
        message: "Pixel session started",
        payload: { session_id: visit.session_id, page_url: visit.page_url },
        initiator: "pixel",
        result: "info"
      )
    end
  end
end
