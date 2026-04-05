class OfficerComplianceReminderJob < ApplicationJob
  queue_as :mailers

  def perform(organization_id, _requested_by_id)
    organization = Organization.find(organization_id)
    sent_count = 0
    failed_count = 0

    organization.officer_appointments.compliance_incomplete.includes(:member, :role_definition).find_each do |appointment|
      appointment_sent_count = 0

      organization.statutory_notice_recipients.push(appointment.member.email).compact_blank.uniq.each do |recipient_email|
        StatutoryMailer.with(
          organization:,
          officer_appointment: appointment,
          recipient_email:
        ).officer_compliance_reminder.deliver_now
        sent_count += 1
        appointment_sent_count += 1
      rescue StandardError => error
        failed_count += 1
        SystemError.capture!(
          error:,
          module_name: "statutory.officer_compliance_reminder",
          severity: "error",
          organization:,
          source: appointment,
          context: { recipient_email: }
        )
      end

      appointment.update!(compliance_reminder_sent_at: Time.current) if appointment_sent_count.positive?
    end

    raise ReminderDeliveryFailure, "One or more officer compliance reminder deliveries failed." if failed_count.positive?

    sent_count
  end
end
