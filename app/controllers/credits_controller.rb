# frozen_string_literal: true

class CreditsController < ApplicationController
  before_action :authenticate_user!

  def show
    return redirect_to admin_accounts_path if current_user.super_admin?

    @account = current_user.account
    @pagy, @transactions = pagy(:offset, @account.credit_transactions.recent, limit: 20)
  end
end
