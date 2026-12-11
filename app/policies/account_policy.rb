# frozen_string_literal: true

class AccountPolicy < ApplicationPolicy
  def index? = user.super_admin?
  def show? = user.super_admin?
  def create? = user.super_admin?
  def new? = create?
  def update? = user.super_admin?
  def edit? = update?

  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.all if user.super_admin?

      scope.none
    end
  end
end
