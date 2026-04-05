class MinuteApprovalReminderJob < ApplicationJob
  queue_as :default

  def perform(organization_id, minute_record_id)
    organization = Organization.find(organization_id)
    minute_record = organization.minute_records.find(minute_record_id)
    return unless minute_record.circulated?

    Notification.publish!(
      organization:,
      users: organization.governance_notification_recipients,
      notification_type: "minutes_approval_reminder",
      message: "#{minute_record.title} is still waiting for approval.",
      source: minute_record
    )
  end
end
