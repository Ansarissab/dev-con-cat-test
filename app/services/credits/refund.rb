# frozen_string_literal: true

module Credits
  class Refund
    def call(account:, verification:, amount:)
      return if amount <= 0

      account.with_lock do
        next if verification.credit_transactions.exists?(kind: :refund)

        balance = account.credits_remaining + amount
        account.update!(
          credits_remaining: balance,
          credits_used_this_cycle: [ account.credits_used_this_cycle - amount, 0 ].max
        )

        verification.credit_transactions.create!(
          account: account,
          lead: verification.lead,
          kind: :refund,
          amount: amount,
          balance_after: balance,
          description: "Unused verification credits"
        )
      end
    end
  end
end
