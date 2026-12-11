# frozen_string_literal: true

RSpec.shared_context "with tenant" do
  let(:account) { create(:account) }
  let(:pixel) { create(:pixel, account: account) }

  around do |example|
    ActsAsTenant.with_tenant(account) { example.run }
  end
end
