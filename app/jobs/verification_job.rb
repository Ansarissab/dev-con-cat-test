# frozen_string_literal: true

class VerificationJob < ApplicationJob
  queue_as :verification

  def perform(lead_id)
    lead = ActsAsTenant.without_tenant { Lead.find(lead_id) }

    ActsAsTenant.with_tenant(lead.account) do
      lead.with_lock do
        next if active_verification?(lead)

        Verifications::Process.new(lead).call
      end
    end
  end

  private

  def active_verification?(lead)
    lead.verifications
        .where(status: %i[pending running])
        .where("created_at > ?", 10.minutes.ago)
        .exists?
  end
end
