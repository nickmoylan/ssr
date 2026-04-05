class OfficerAppointmentsController < ApplicationController
  before_action :require_governance_management!
  before_action :set_officer_appointment, only: %i[show edit update]

  def index
    @officer_filter = params[:filter].presence_in(%w[missing_consent missing_qualification incomplete]) || "all"
    @officer_appointments = filtered_officer_appointments.order(:status, :appointed_on)
    @missing_consent = current_organization.officer_appointments.missing_consent.includes(:member, :role_definition)
    @missing_qualification = current_organization.officer_appointments.missing_qualification.includes(:member, :role_definition)
  end

  def show
  end

  def edit
  end

  def update
    if @officer_appointment.update(officer_appointment_params)
      redirect_to @officer_appointment, notice: "Officer compliance record updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def send_reminders
    if current_organization.officer_appointments.compliance_incomplete.none?
      redirect_to officer_appointments_path, alert: "There are no incomplete officer compliance records right now."
      return
    end

    unless current_organization.settings_resolver.email_ready?
      redirect_to officer_appointments_path, alert: "Email delivery is not configured for this environment. Update the sender details or SMTP settings first."
      return
    end

    OfficerComplianceReminderJob.perform_later(current_organization.id, current_member.id)
    redirect_to officer_appointments_path, notice: "Officer compliance reminders queued."
  end

  private
    def filtered_officer_appointments
      scope = current_organization.officer_appointments.includes(:member, :role_definition)

      case @officer_filter
      when "missing_consent"
        scope.missing_consent
      when "missing_qualification"
        scope.missing_qualification
      when "incomplete"
        scope.compliance_incomplete
      else
        scope
      end
    end

    def set_officer_appointment
      @officer_appointment = current_organization.officer_appointments.find(params[:id])
    end

    def officer_appointment_params
      params.expect(officer_appointment: [ :consent_on, :qualification_certified_on, :status, :qualification_status, :disqualification_checked_on, :eligibility_notes, :notes ])
    end
end
