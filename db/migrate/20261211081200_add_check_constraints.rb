# frozen_string_literal: true

class AddCheckConstraints < ActiveRecord::Migration[8.1]
  def change
    add_check_constraint :accounts, "plan IN (0, 1, 2)", name: "accounts_plan_check"
    add_check_constraint :accounts, "status IN (0, 1, 2)", name: "accounts_status_check"
    add_check_constraint :accounts,
                         "monthly_credit_allowance >= 0 AND credits_used_this_cycle >= 0 " \
                         "AND credits_remaining >= 0 AND avg_daily_burn >= 0",
                         name: "accounts_credits_check"

    add_check_constraint :users, "role IN (0, 1, 2)", name: "users_role_check"
    add_check_constraint :users, "account_id IS NOT NULL OR role = 0",
                         name: "users_account_for_non_super_admin_check"

    add_check_constraint :layers, "credit_cost >= 0", name: "layers_credit_cost_check"

    add_check_constraint :leads, "status IN (0, 1, 2, 3, 4)", name: "leads_status_check"
    add_check_constraint :leads, "form_dwell_ms >= 0", name: "leads_form_dwell_check"

    add_check_constraint :verifications, "status IN (0, 1, 2, 3, 4)",
                         name: "verifications_status_check"
    add_check_constraint :verifications, "verdict IN (0, 1, 2, 3)",
                         name: "verifications_verdict_check"
    add_check_constraint :verifications, "score >= 0 AND score <= 100",
                         name: "verifications_score_check"
    add_check_constraint :verifications, "credits_charged >= 0",
                         name: "verifications_credits_check"

    add_check_constraint :layer_results, "state IN (0, 1, 2, 3, 4)",
                         name: "layer_results_state_check"
    add_check_constraint :layer_results, "outcome IN (0, 1, 2, 3, 4)",
                         name: "layer_results_outcome_check"

    add_check_constraint :consent_certificates, "status IN (0, 1)",
                         name: "consent_certificates_status_check"

    add_check_constraint :credit_transactions, "kind IN (0, 1, 2, 3)",
                         name: "credit_transactions_kind_check"
    add_check_constraint :credit_transactions, "amount <> 0",
                         name: "credit_transactions_amount_check"
    add_check_constraint :credit_transactions, "balance_after >= 0",
                         name: "credit_transactions_balance_check"
  end
end
