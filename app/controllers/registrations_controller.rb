class RegistrationsController < ApplicationController
  skip_before_action :require_authentication, only: %i[new create]

  def new
    redirect_to dashboard_path if current_user

    @user = User.new
    @organization = Organization.new(timezone: "UTC")
  end

  def create
    @user = User.new(user_params)
    @organization = Organization.new(organization_params)

    ActiveRecord::Base.transaction do
      @user.save!
      @organization.save!
      member = @organization.members.create!(
        user: @user,
        first_name: first_name_from(@user.name),
        last_name: last_name_from(@user.name),
        email: @user.email,
        status: "active",
        financial_status: "financial",
        notes: "Primary organisation administrator."
      )
      @user.organization_memberships.create!(
        organization: @organization,
        member:,
        role: "org_admin",
        active: true,
        invited_at: Time.current,
        accepted_at: Time.current
      )
    end

    session[:user_id] = @user.id
    session[:organization_membership_id] = @user.organization_memberships.latest.first.id
    redirect_to onboarding_path, notice: "Your organisation is ready for onboarding."
  rescue ActiveRecord::RecordInvalid
    render :new, status: :unprocessable_entity
  end

  private
    def user_params
      params.expect(user: [ :name, :email, :password, :password_confirmation ])
    end

    def organization_params
      params.expect(organization: [ :name, :legal_name, :slug, :timezone, :primary_contact_email, :primary_contact_phone ])
    end

    def first_name_from(name)
      name.to_s.split.first.presence || "Admin"
    end

    def last_name_from(name)
      name.to_s.split.drop(1).join(" ").presence || "User"
    end
end
