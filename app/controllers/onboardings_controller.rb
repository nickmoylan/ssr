class OnboardingsController < ApplicationController
  before_action :require_settings_management!

  def show
    load_onboarding_state
  end

  def update
    if current_organization.update(organization_params)
      redirect_to onboarding_path, notice: "Organisation details updated."
    else
      load_onboarding_state
      render :show, status: :unprocessable_entity
    end
  end

  private
    def load_onboarding_state
      @organization = current_organization
      @constitution_document = current_organization.constitution_documents.new(
        version_label: "Constitution v1",
        effective_on: Date.current
      )
      @latest_constitution_document = current_organization.latest_constitution_document
      @pending_constitution_document = current_organization.pending_constitution_document
      @proposed_rule_set = current_organization.latest_proposed_governance_rule_set
      @active_rule_set = current_organization.active_governance_rule_set
    end

    def organization_params
      params.expect(organization: [ :name, :legal_name, :slug, :timezone, :primary_contact_email, :primary_contact_phone ])
    end
end
