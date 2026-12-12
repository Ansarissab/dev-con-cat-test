# frozen_string_literal: true

class DemoController < ApplicationController
  layout false

  def show
    @demo_profile = next_profile
  end

  private

  def next_profile
    available = available_profiles
    available.first || MockData.leads.first
  end

  def available_profiles
    account = Account.find_by(external_id: "acct_solarpro")
    return MockData.leads unless account

    used = ActsAsTenant.with_tenant(account) do
      Lead.where("submitted_at >= ?", 30.days.ago).pluck(:email, :phone)
    end

    MockData.leads.reject { |profile| used.include?([ profile["email"], profile["phone"] ]) }
  end
end
