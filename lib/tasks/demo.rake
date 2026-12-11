# frozen_string_literal: true

namespace :demo do
  desc "Run the verification pipeline for every lead"
  task verify_leads: :environment do
    lead_ids = Lead.unscoped.pluck(:id)

    lead_ids.each do |id|
      lead = Lead.unscoped.find(id)
      ActsAsTenant.with_tenant(lead.account) do
        Verifications::Process.new(lead).call
      end
    end

    puts "Processed #{lead_ids.size} leads."
  end
end
