# frozen_string_literal: true

class ActivitiesController < AuthenticatedController
  def index
    authorize Activity
    as_super_admin { load_activities }
  end

  private

  def load_activities
    @pagy, @activities = paginate(
      policy_scope(Activity).includes(:account, :lead, :verification).recent,
      limit: 30
    )
  end
end
