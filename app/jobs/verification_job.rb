# frozen_string_literal: true

class VerificationJob < ApplicationJob
  queue_as :verification

  def perform(lead_id)
    lead = ActsAsTenant.without_tenant { Lead.find(lead_id) }

    ActsAsTenant.with_tenant(lead.account) do
      Verifications::Process.new(lead).call
    end
  end
end
