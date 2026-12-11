# frozen_string_literal: true

class CertificateVerificationsController < ApplicationController
  def show
    @certificate = ActsAsTenant.without_tenant do
      ConsentCertificate.find_by(digest: params[:digest])
    end

    return render_not_found unless @certificate

    @valid = @certificate.verified?

    respond_to do |format|
      format.html
      format.json { render json: verification_json }
    end
  end

  private

  def verification_json
    {
      valid: @valid,
      serial_number: @certificate.serial_number,
      digest: @certificate.digest,
      issued_at: @certificate.issued_at.iso8601,
      status: @certificate.status,
      verdict: @certificate.payload.dig("verification", "verdict")
    }
  end

  def render_not_found
    respond_to do |format|
      format.html { render :not_found, status: :not_found }
      format.json { render json: { error: "Certificate not found" }, status: :not_found }
    end
  end
end
