class OrganizationsController < ApplicationController
  before_action :require_settings_management!

  def update
    if current_organization.update(organization_params)
      redirect_back fallback_location: onboarding_path, notice: "Organisation details updated."
    else
      redirect_back fallback_location: onboarding_path, alert: current_organization.errors.full_messages.to_sentence
    end
  end

  private
    def organization_params
      params.expect(organization: [ :name, :legal_name, :slug, :timezone, :primary_contact_email, :primary_contact_phone ])
    end
end
