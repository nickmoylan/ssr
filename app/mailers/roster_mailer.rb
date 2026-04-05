class RosterMailer < ApplicationMailer
  def availability_request
    @event = params[:event]
    @member = params[:member]
    @organization_display_name = settings_resolver.organization_display_name

    mail(
      to: @member.email,
      subject: "#{@event.title}: availability request",
      from: settings_resolver.from_address,
      reply_to: settings_resolver.reply_to_email
    )
  end

  def assignment_notification
    @event = params[:event]
    @member = params[:member]
    @assignment = params[:assignment]
    @organization_display_name = settings_resolver.organization_display_name

    mail(
      to: @member.email,
      subject: "#{@event.title}: roster assignment",
      from: settings_resolver.from_address,
      reply_to: settings_resolver.reply_to_email
    )
  end

  def availability_reminder
    @event = params[:event]
    @member = params[:member]
    @organization_display_name = settings_resolver.organization_display_name

    mail(
      to: @member.email,
      subject: "#{@event.title}: reminder to respond",
      from: settings_resolver.from_address,
      reply_to: settings_resolver.reply_to_email
    )
  end

  def assignment_reminder
    @event = params[:event]
    @member = params[:member]
    @assignment = params[:assignment]
    @organization_display_name = settings_resolver.organization_display_name

    mail(
      to: @member.email,
      subject: "#{@event.title}: reminder to confirm your role",
      from: settings_resolver.from_address,
      reply_to: settings_resolver.reply_to_email
    )
  end
end
