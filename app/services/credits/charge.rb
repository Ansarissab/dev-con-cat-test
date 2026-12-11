# frozen_string_literal: true

module Credits
  class Charge
    def call(account:, verification:, amount:)
      return if amount <= 0

      account.with_lock do
        existing = verification.credit_transactions.find_by(kind: :charge)
        next existing if existing

        raise InsufficientCredits if account.credits_remaining < amount

        balance = account.credits_remaining - amount
        account.update!(
          credits_remaining: balance,
          credits_used_this_cycle: account.credits_used_this_cycle + amount
        )

        verification.credit_transactions.create!(
          account: account,
          lead: verification.lead,
          kind: :charge,
          amount: -amount,
          balance_after: balance,
          description: "Verification charge"
        )
      end
    end
  end
end
