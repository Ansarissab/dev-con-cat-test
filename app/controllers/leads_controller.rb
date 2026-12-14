# frozen_string_literal: true

class LeadsController < ApplicationController
  before_action :authenticate_user!

  def index
    authorize Lead

    if current_user.super_admin?
      ActsAsTenant.without_tenant { load_leads }
    else
      load_leads
    end
  end

  def show
    @lead = policy_scope(Lead).find(params[:id])
    authorize @lead
    ActsAsTenant.current_tenant = @lead.account

    @verification = @lead.latest_verification
    @certificate = @lead.consent_certificates.order(created_at: :desc).first
    @layer_results = @verification&.layer_results&.order(:id) || LayerResult.none
    @activities = @lead.activities.recent.limit(50)
    @visit = @lead.visit
    @crm_matches = CrmRecord.where("phone = :phone OR email = :email",
                                   phone: @lead.phone, email: @lead.email).order(:recorded_at)
  end

  private

  def not_found_redirect_path = leads_path
  def not_found_message = "Lead not found."

  def load_leads
    @pagy, leads = pagy(:offset, filtered_scope, limit: 20)
    @leads = leads.to_a
    @latest_verifications = Verification.unscoped
                                        .where(lead_id: @leads.map(&:id))
                                        .order(:created_at)
                                        .group_by(&:lead_id)
                                        .transform_values(&:last)
  end

  def filtered_scope
    scope = policy_scope(Lead).includes(:account, :pixel).recent

    if params[:q].present?
      query = "%#{params[:q].strip}%"
      scope = scope.where(
        "leads.email ILIKE :q OR leads.phone ILIKE :q OR leads.first_name ILIKE :q " \
        "OR leads.last_name ILIKE :q",
        q: query
      )
    end

    scope = scope.where(status: params[:status]) if params[:status].present?

    if params[:verdict].present?
      matching_ids = Verification.unscoped.where(verdict: params[:verdict]).select(:lead_id)
      with_verdict = scope.where(id: matching_ids)

      scope =
        if params[:verdict] == "pending"
          no_verification_ids = Lead.unscoped.where.missing(:verifications).select(:id)
          with_verdict.or(scope.where(id: no_verification_ids))
        else
          with_verdict
        end
    end

    scope
  end
end
