# frozen_string_literal: true

require "rails_helper"

RSpec.describe Credits::Refund do
  include_context "with tenant"

  let(:lead) { create(:lead, account: account, pixel: pixel) }
  let(:verification) { create(:verification, lead: lead) }
  let(:service) { described_class.new }
  let(:run) { -> { service.call(account: account, verification: verification, amount: 3) } }

  it "credits the account back and records a transaction" do
    expect { run.call }.to change { account.reload.credits_remaining }.by(3)

    transaction = verification.credit_transactions.refund.last
    expect(transaction.amount).to eq(3)
    expect(transaction.balance_after).to eq(account.credits_remaining)
  end

  it "is idempotent for the same verification" do
    run.call

    expect { run.call }.not_to change { account.reload.credits_remaining }
    expect(verification.credit_transactions.refund.count).to eq(1)
  end
end
