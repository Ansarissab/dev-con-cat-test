# frozen_string_literal: true

class ConsentCertificatesController < ApplicationController
  before_action :authenticate_user!

  def show
    @certificate = find_authorized(ConsentCertificate)
    ActsAsTenant.current_tenant = @certificate.account
  end

  private

  def not_found_redirect_path = leads_path
  def not_found_message = "Certificate not found."
end
