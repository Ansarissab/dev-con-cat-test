# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Mock lead scenarios" do
  let(:expected_verdicts) do
    mapping = {
      "ACCEPT" => "accept",
      "REVIEW" => "review",
      "REJECT" => "reject",
      "REJECT_DUPLICATE" => "reject"
    }

    MockData.json("leads.json").fetch("leads").to_h do |lead|
      [ lead["lead_id"], mapping.fetch(lead["expected_verdict"]) ]
    end
  end

  before do
    MockDataSeeder.call
  end

  it "matches the expected verdict of every mock lead" do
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

          if verification.reason_codes.any? { |code| code.start_with?("hard_stop:") }
            expect(verification.score).to eq(0), "#{lead.external_id} score"
          end
        end
      end
    end

    expect(verifications.fetch("L-1004").reason_codes).to include("hard_stop:duplicate_detection")
    expect(verifications.fetch("L-1012").reason_codes).to include("warning:duplicate_detection")
  end
end
