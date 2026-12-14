# frozen_string_literal: true

class LayerPolicy < ApplicationPolicy
  def index? = user.super_admin?
  def show? = user.super_admin?
  def update? = user.super_admin?
  def edit? = update?

  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.all if user.super_admin?

      scope.none
    end
  end
end
