# frozen_string_literal: true

require "rails_helper"

RSpec.describe Credits::Charge do
  include_context "with tenant"

  subject(:charge) { described_class.new.call(account: account, verification: verification, amount: 10) }

  let(:lead) { create(:lead, account: account, pixel: pixel) }
  let(:verification) { create(:verification, lead: lead) }

  it "debits the account and records a transaction" do
    expect { charge }.to change { account.reload.credits_remaining }.by(-10)

    transaction = verification.credit_transactions.charge.last
    expect(transaction.amount).to eq(-10)
    expect(transaction.balance_after).to eq(account.credits_remaining)
  end

  it "is idempotent for the same verification" do
    charge

    expect { charge }.not_to change { account.reload.credits_remaining }
    expect(verification.credit_transactions.charge.count).to eq(1)
  end

  context "when the account is short on credits" do
    before { account.update!(credits_remaining: 5) }

    it "raises and leaves the balance untouched" do
      expect { charge }.to raise_error(Credits::InsufficientCredits)
      expect(account.reload.credits_remaining).to eq(5)
      expect(verification.credit_transactions).to be_empty
    end
  end
end
