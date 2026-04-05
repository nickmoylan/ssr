class CapturedActionReminderJob < ApplicationJob
  queue_as :default

  def perform(organization_id, action_item_id)
    organization = Organization.find(organization_id)
    action_item = organization.action_items.find(action_item_id)
    return if action_item.done?
    return if action_item.meeting&.capture_sessions&.empty?
    return unless action_item.overdue?

    Notification.publish!(
      organization:,
      users: [ action_item.owner ],
      notification_type: "overdue_action_reminder",
      message: "#{action_item.title} is overdue from a captured meeting.",
      source: action_item
    )
  end
end
