module Settings
  class EmailController < BaseController
    before_action :require_communications_management!

    def show
      @email_setting = settings_record(:email_setting)
      @communication_setting = settings_record(:communication_setting)
    end

    def test_delivery
      email_setting = settings_record(:email_setting)
      recipient_email = params[:recipient_email].to_s.strip

      if recipient_email.blank? || recipient_email !~ URI::MailTo::EMAIL_REGEXP
        redirect_to settings_email_path, alert: "Enter a valid recipient email for the test message."
        return
      end

      unless settings_resolver.email_ready?
        redirect_to settings_email_path, alert: "Email is not configured yet. Add the sender details and SMTP settings first."
        return
      end

      email_setting.update!(
        last_test_recipient_email: recipient_email,
        last_test_status: "queued",
        last_test_message: "Queued for delivery.",
        last_test_requested_at: Time.current,
        last_test_completed_at: nil
      )

      Settings::SendTestEmailJob.perform_later(current_organization.id, recipient_email, current_member.id)
      redirect_to settings_email_path, notice: "Test email queued. Refresh this page after the job runs to see the result."
    rescue StandardError => error
      email_setting.update(
        last_test_recipient_email: recipient_email,
        last_test_status: "failed",
        last_test_message: error.message.truncate(500),
        last_test_requested_at: Time.current,
        last_test_completed_at: Time.current
      )
      SystemError.capture!(
        error:,
        module_name: "settings.email",
        severity: "error",
        organization: current_organization,
        context: { recipient_email: }
      )
      redirect_to settings_email_path, alert: "Could not queue the test email."
    end
  end
end
