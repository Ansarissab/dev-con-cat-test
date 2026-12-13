# frozen_string_literal: true

require "rails_helper"

RSpec.describe MockDataSeeder do
  before { described_class.call }

  it "enables only the modules listed for each mock account" do
    expected = MockData.json("accounts.json").fetch("accounts")
                       .to_h { |account| [ account["account_id"], account["enabled_modules"] ] }

    Account.unscoped.order(:external_id).each do |account|
      ActsAsTenant.with_tenant(account) do
        expect(account.enabled_layer_keys.sort)
          .to eq(expected.fetch(account.external_id).sort), account.external_id
      end
    end
  end

  it "keeps every pixel within its account layers" do
    Pixel.unscoped.find_each do |pixel|
      ActsAsTenant.with_tenant(pixel.account) do
        expect(pixel.enabled_layer_keys - pixel.account.enabled_layer_keys)
          .to be_empty, pixel.public_id
      end
    end
  end

  it "scopes the layers association to enabled layers" do
    account = Account.find_by!(external_id: "acct_autoinsure")

    expect(ActsAsTenant.with_tenant(account) { account.layers.active.count }).to eq(5)
  end

  it "does not reset credit balances once the ledger has entries" do
    account = Account.find_by!(external_id: "acct_solarpro")

    ActsAsTenant.with_tenant(account) do
      account.update!(credits_remaining: 123)
      create(:credit_transaction, account: account, amount: -1, balance_after: 123)
    end

    described_class.call

    expect(account.reload.credits_remaining).to eq(123)
  end

  it "seeds the low-credit account with fewer layers" do
    account = Account.find_by!(external_id: "acct_autoinsure")

    expect(ActsAsTenant.with_tenant(account) { account.enabled_layer_keys.size }).to eq(5)
  end
end
