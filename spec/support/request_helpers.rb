# frozen_string_literal: true

module RequestHelpers
  def create_pixel_for(account, **attrs)
    ActsAsTenant.with_tenant(account) { create(:pixel, account: account, **attrs) }
  end

  def create_lead_for(account, pixel: nil, **attrs)
    ActsAsTenant.with_tenant(account) do
      pixel ||= create(:pixel, account: account)
      create(:lead, account: account, pixel: pixel, **attrs)
    end
  end

  def create_certificate_for(account)
    ActsAsTenant.with_tenant(account) do
      pixel = create(:pixel, account: account)
      lead = create(:lead, account: account, pixel: pixel)
      verification = create(:verification, lead: lead)
      create(:consent_certificate, verification: verification)
    end
  end
end

RSpec.configure do |config|
  config.include RequestHelpers, type: :request
end
