# frozen_string_literal: true

require "rails_helper"

RSpec.describe Credits::Refund do
  include_context "with tenant"

  subject(:refund) { described_class.new.call(account: account, verification: verification, amount: 3) }

  let(:lead) { create(:lead, account: account, pixel: pixel) }
  let(:verification) { create(:verification, lead: lead) }

  it "credits the account back and records a transaction" do
    expect { refund }.to change { account.reload.credits_remaining }.by(3)

    transaction = verification.credit_transactions.refund.last
    expect(transaction.amount).to eq(3)
    expect(transaction.balance_after).to eq(account.credits_remaining)
  end

  it "is idempotent for the same verification" do
    refund

    expect { refund }.not_to change { account.reload.credits_remaining }
    expect(verification.credit_transactions.refund.count).to eq(1)
  end
end
