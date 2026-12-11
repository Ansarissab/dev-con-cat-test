# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Mock lead scenarios" do
  let(:expected_verdicts) do
    {
      "L-1001" => "accept",
      "L-1002" => "reject",
      "L-1003" => "review",
      "L-1004" => "reject",
      "L-1005" => "reject",
      "L-1006" => "reject",
      "L-1007" => "review",
      "L-1008" => "review",
      "L-1009" => "reject",
      "L-1010" => "reject",
      "L-1011" => "review",
      "L-1012" => "review"
    }
  end

  let(:hard_stop_leads) { %w[L-1002 L-1004 L-1005 L-1006 L-1009 L-1010] }

  before do
    MockDataSeeder.call
  end

  it "derives a verdict for every mock lead" do
    verifications = {}

    Lead.unscoped.order(:external_id).each do |lead|
      ActsAsTenant.with_tenant(lead.account) do
        verification = Verifications::Process.new(lead).call
        verifications[lead.external_id] = verification

        aggregate_failures do
          expect(verification.verdict).to eq(expected_verdicts.fetch(lead.external_id)),
                                          "#{lead.external_id} verdict"
          expect(lead.reload.status).to eq("completed"), "#{lead.external_id} lead status"
          expect(verification.consent_certificate).to be_present, "#{lead.external_id} certificate"

          if hard_stop_leads.include?(lead.external_id)
            expect(verification.reason_codes).to include(a_string_starting_with("hard_stop:")),
                                                "#{lead.external_id} hard stop"
            expect(verification.score).to eq(0), "#{lead.external_id} score"
          end
        end
      end
    end

    expect(verifications.fetch("L-1004").reason_codes).to include("hard_stop:duplicate_detection")
    expect(verifications.fetch("L-1012").reason_codes).to include("warning:duplicate_detection")
  end
end
