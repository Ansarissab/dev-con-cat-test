# frozen_string_literal: true

module Sse
  class ActivityStream
    POLL_INTERVAL = 0.5
    MAX_DURATION = 60

    def initialize(stream:, lead:, last_event_id: 0)
      @stream = stream
      @lead = lead
      @last_event_id = last_event_id
    end

    def call
      deadline = MAX_DURATION.seconds.from_now

      loop do
        activities = @lead.activities.where("id > ?", @last_event_id).order(:id).limit(50)
        activities.each { |activity| write(activity) }

        break if finished?
        break if Time.current >= deadline

        @stream.write(": keep-alive\n\n")
        sleep POLL_INTERVAL
      end
    end

    private

    def write(activity)
      @last_event_id = activity.id
      @stream.write(Sse::ActivityEvent.call(activity))
    end

    def finished?
      @lead.latest_verification&.status&.in?(%w[completed failed on_hold])
    end
  end
end
