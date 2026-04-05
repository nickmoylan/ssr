class StatutoryMailer < ApplicationMailer
  def dispute_step_reminder
    @dispute = params[:dispute]
    @dispute_step = params[:dispute_step]

    mail(
      to: params[:recipient_email],
      from: settings_resolver.from_address,
      reply_to: settings_resolver.reply_to_email,
      subject: "#{@dispute.title}: #{dispute_step_subject}"
    )
  end

  def filing_reminder
    @regulatory_filing = params[:regulatory_filing]

    mail(
      to: params[:recipient_email],
      from: settings_resolver.from_address,
      reply_to: settings_resolver.reply_to_email,
      subject: "#{@regulatory_filing.filing_type.humanize}: filing reminder"
    )
  end

  def officer_compliance_reminder
    @officer_appointment = params[:officer_appointment]

    mail(
      to: params[:recipient_email],
      from: settings_resolver.from_address,
      reply_to: settings_resolver.reply_to_email,
      subject: "#{@officer_appointment.role_definition.name}: officer compliance reminder"
    )
  end

  private
    def dispute_step_subject
      @dispute_step.overdue? ? "procedural step overdue" : "procedural step due soon"
    end
end
