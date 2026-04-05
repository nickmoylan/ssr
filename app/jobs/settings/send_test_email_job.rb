module Settings
  class SendTestEmailJob < ApplicationJob
    queue_as :mailers

    def perform(organization_id, recipient_email, member_id)
      organization = Organization.find(organization_id)
      member = organization.members.find(member_id)
      email_setting = organization.email_setting

      SettingsMailer.with(
        organization:,
        member:,
        recipient_email:,
        message: "This confirms that email delivery is using the current sender and reply-to settings."
      ).test_email.deliver_now

      email_setting.update!(
        last_test_recipient_email: recipient_email,
        last_test_status: "sent",
        last_test_message: "Delivered successfully.",
        last_test_completed_at: Time.current
      )
    rescue StandardError => error
      email_setting&.update(
        last_test_recipient_email: recipient_email,
        last_test_status: "failed",
        last_test_message: error.message.truncate(500),
        last_test_completed_at: Time.current
      )
      SystemError.capture!(
        error:,
        module_name: "settings.email",
        severity: "error",
        organization:,
        context: { recipient_email:, job_class: self.class.name }
      )
      raise
    end
  end
end
