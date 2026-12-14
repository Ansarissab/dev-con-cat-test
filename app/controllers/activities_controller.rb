# frozen_string_literal: true

class ActivitiesController < ApplicationController
  before_action :authenticate_user!

  def index
    authorize Activity
    as_super_admin { load_activities }
  end

  private

  def load_activities
    @pagy, activities = pagy(
      :offset,
      policy_scope(Activity).includes(:account, :lead, :verification).recent,
      limit: 30
    )
    @activities = activities.to_a
  end
end
