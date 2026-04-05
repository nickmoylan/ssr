class UpdateMailer < ApplicationMailer
  def publication
    @update = params[:update]
    @member = params[:member]
    @delivery = params[:delivery]

    mail(
      to: @member.email,
      subject: @update.subject,
      from: settings_resolver.from_address,
      reply_to: settings_resolver.reply_to_email
    )
  end
end
