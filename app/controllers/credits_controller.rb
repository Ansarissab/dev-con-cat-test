# frozen_string_literal: true

class CreditsController < ApplicationController
  before_action :authenticate_user!

  def show
    return redirect_to admin_accounts_path if current_user.super_admin?
    return redirect_to authenticated_root_path unless current_user.account_admin?

    @account = current_user.account
    @pagy, @transactions = pagy(:offset, @account.credit_transactions.recent, limit: 20)
  end
end
