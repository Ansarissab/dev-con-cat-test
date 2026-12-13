# frozen_string_literal: true

class VerificationJob < ApplicationJob
  queue_as :verification

  def perform(lead_id)
    lead = ActsAsTenant.without_tenant { Lead.find(lead_id) }
    error = nil

    ActsAsTenant.with_tenant(lead.account) do
      lead.with_lock do
        next if active_verification?(lead)

        begin
          Verifications::Process.new(lead).call
        rescue StandardError => job_error
          error = job_error
        end
      end
    end

    raise error if error
  end

  private

  def active_verification?(lead)
    lead.verifications
        .where(status: %i[pending running])
        .where("created_at > ?", 10.minutes.ago)
        .exists?
  end
end
