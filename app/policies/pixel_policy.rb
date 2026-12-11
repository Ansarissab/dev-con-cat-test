# frozen_string_literal: true

class PixelPolicy < ApplicationPolicy
  def index? = true

  def show?
    user.super_admin? || record.account_id == user.account_id
  end

  def create?
    user.account_admin? || user.super_admin?
  end

  def new? = create?

  def edit? = update?

  def update?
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
