# frozen_string_literal: true

class DashboardController < AuthenticatedController
  def index
    return redirect_to admin_accounts_path if current_user.super_admin?

    @account = current_user.account
    @recent_activities = @account.activities.includes(:lead).recent.limit(8)
  end
end
