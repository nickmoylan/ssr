class SettingsMailer < ApplicationMailer
  def test_email
    @organization = params[:organization]
    @member = params[:member]
    @message = params[:message]
    @organization_display_name = settings_resolver.organization_display_name
    @from_address = settings_resolver.from_address
    @reply_to_email = settings_resolver.reply_to_email

    mail(
      to: params[:recipient_email],
      subject: "#{settings_resolver.publication_label}: email test",
      from: settings_resolver.from_address,
      reply_to: settings_resolver.reply_to_email
    )
  end
end
