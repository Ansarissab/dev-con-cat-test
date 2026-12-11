# frozen_string_literal: true

class ConsentCertificatePolicy < ApplicationPolicy
  def show?
    user.super_admin? || record.account_id == user.account_id
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.unscoped if user.super_admin?

      scope.all
    end
  end
end
