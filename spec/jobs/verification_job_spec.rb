# frozen_string_literal: true

require "rails_helper"

RSpec.describe VerificationJob do
  include_context "with tenant"

  let(:lead) { create(:lead, account: account, pixel: pixel) }

  it "skips when a verification is already active" do
    ActsAsTenant.with_tenant(account) { create(:verification, lead: lead, status: :running) }

    allow(Verifications::Process).to receive(:new)

    described_class.perform_now(lead.id)

    expect(Verifications::Process).not_to have_received(:new)
  end

  it "commits the failure cleanup before raising" do
    allow(Layers::MockRunner).to receive(:new).and_raise(RuntimeError, "boom")

    expect { described_class.perform_now(lead.id) }.to raise_error(RuntimeError, "boom")

    run = Verification.unscoped.order(:id).last
    expect(run.status).to eq("failed")
    expect(run.credit_transactions.map(&:kind)).to contain_exactly("charge", "refund")
  end

  it "runs the processor inside the lead's tenant" do
    captured_tenant = nil
    processor = instance_double(Verifications::Process, call: true)

    allow(Verifications::Process).to receive(:new) do |_found_lead|
      captured_tenant = ActsAsTenant.current_tenant
      processor
    end

    described_class.perform_now(lead.id)

    expect(processor).to have_received(:call)
    expect(captured_tenant).to eq(account)
  end
end
