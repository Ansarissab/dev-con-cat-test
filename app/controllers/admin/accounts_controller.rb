# frozen_string_literal: true

module Admin
  class AccountsController < ApplicationController
    before_action :authenticate_user!

    def index
      authorize Account
      @pagy, accounts = pagy(:offset, policy_scope(Account).includes(account_layers: :layer).order(:company_name), limit: 20)
      @accounts = ActsAsTenant.without_tenant { accounts.to_a }
      @total_credits = Account.sum(:credits_remaining)
      @past_due_count = Account.past_due.count
      @at_risk_count = Account.all.count(&:at_risk?)
      @hold_counts = Verification.unscoped.on_hold.group(:account_id).count
    end

    def show
      @account = policy_scope(Account).find(params[:id])
      authorize @account
      ActsAsTenant.current_tenant = @account

      @users = @account.users.order(:name).to_a
      @pixels = @account.pixels.order(:name).to_a
      @verifications = @account.verifications.includes(:lead).order(created_at: :desc).limit(10).to_a
      @credit_transactions = @account.credit_transactions.order(created_at: :desc).limit(10).to_a
      @consensus_policy = @account.consensus_policies.active.first
    end

    def new
      authorize Account
      @account = Account.new
      @layers = Layer.active.order(:name)
      @selected_layer_ids = []
    end

    def create
      authorize Account
      @account = Account.new(account_params)
      @account.public_id = @account.external_id if @account.external_id.present?

      if @account.save
        ActsAsTenant.with_tenant(@account) { sync_layers(@account) }
        redirect_to admin_account_path(@account), notice: "Account created."
      else
        @layers = Layer.active.order(:name)
        @selected_layer_ids = selected_layer_ids
        render :new, status: :unprocessable_content
      end
    end

    def edit
      @account = policy_scope(Account).find(params[:id])
      authorize @account
      ActsAsTenant.current_tenant = @account
      @layers = Layer.active.order(:name)
      @selected_layer_ids = @account.account_layers.enabled.pluck(:layer_id)
    end

    def update
      @account = policy_scope(Account).find(params[:id])
      authorize @account
      ActsAsTenant.current_tenant = @account

      previous_balance = @account.credits_remaining

      if @account.update(account_params)
        record_credit_adjustment(previous_balance)
        sync_layers(@account)
        redirect_to admin_account_path(@account), notice: "Account updated."
      else
        @layers = Layer.active.order(:name)
        @selected_layer_ids = selected_layer_ids
        render :edit, status: :unprocessable_content
      end
    end

    private

    def not_found_redirect_path = admin_accounts_path
    def not_found_message = "Account not found."

    def account_params
      params.require(:account).permit(
        :company_name, :external_id, :plan, :status,
        :monthly_credit_allowance, :credits_used_this_cycle, :credits_remaining,
        :avg_daily_burn, :cycle_start, :cycle_end, :billing_contact
      )
    end

    def selected_layer_ids
      Array(params.dig(:account, :layer_ids)).reject(&:blank?).map(&:to_i)
    end

    def record_credit_adjustment(previous_balance)
      difference = @account.credits_remaining - previous_balance
      return if difference.zero?

      @account.credit_transactions.create!(
        kind: :adjustment,
        amount: difference,
        balance_after: @account.credits_remaining,
        description: "Admin credit adjustment"
      )
    end

    def sync_layers(account)
      return unless params.dig(:account, :layer_ids)

      selected = selected_layer_ids
      Layer.find_each do |layer|
        account.account_layers.find_or_initialize_by(layer: layer)
               .update!(enabled: selected.include?(layer.id))
      end
    end
  end
end
