# frozen_string_literal: true

module Verifications
  class ProcessPending
    def call
      processed = 0

      Lead.unscoped.pluck(:id).each do |lead_id|
        lead = Lead.unscoped.find(lead_id)
        next if Verification.unscoped.where(lead_id: lead_id).exists?

        ActsAsTenant.with_tenant(lead.account) { Process.new(lead).call }
        processed += 1
      end

      processed
    end
  end
end
