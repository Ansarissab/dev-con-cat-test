# frozen_string_literal: true

class ConsentCertificatesController < ApplicationController
  before_action :authenticate_user!

  def show
    @certificate = policy_scope(ConsentCertificate).find(params[:id])
    authorize @certificate
    ActsAsTenant.current_tenant = @certificate.account
  end
end
