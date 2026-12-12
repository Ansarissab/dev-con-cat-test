# frozen_string_literal: true

class ActivityPolicy < ApplicationPolicy
  def index? = true

  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.unscoped if user.super_admin?

      scope.all
    end
  end
end
