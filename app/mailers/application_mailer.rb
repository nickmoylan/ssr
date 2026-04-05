class ApplicationMailer < ActionMailer::Base
  layout "mailer"

  def self.delivery_configured?
    delivery_environment_configured?
  end

  def self.delivery_environment_configured?
    Rails.configuration.x.email_delivery_configured == true
  end

  def self.delivery_channel_label
    case ActionMailer::Base.delivery_method.to_sym
    when :smtp
      "SMTP"
    when :file
      "Local files"
    else
      ActionMailer::Base.delivery_method.to_s.humanize
    end
  end

  def self.delivery_environment_summary
    case ActionMailer::Base.delivery_method.to_sym
    when :smtp
      "SMTP is available and sender details are complete."
    when :file
      "Local delivery is active in development. Messages are written to tmp/mails using the live sender identity."
    else
      "Email delivery is not configured in this environment."
    end
  end

  def settings_resolver
    organization.settings_resolver
  end

  def organization
    params[:organization] || params[:update]&.organization || params[:member]&.organization
  end
end
