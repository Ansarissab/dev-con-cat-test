# frozen_string_literal: true

class LeadPolicy < ApplicationPolicy
  def index? = true

  def show?
    user.super_admin? || record.account_id == user.account_id
  end

  def rerun?
    user.super_admin? ||
      (user.account_admin? && record.account_id == user.account_id)
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.unscoped if user.super_admin?

      scope.all
    end
  end
end
