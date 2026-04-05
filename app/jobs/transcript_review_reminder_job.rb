class TranscriptReviewReminderJob < ApplicationJob
  queue_as :default

  def perform(organization_id, capture_session_id)
    organization = Organization.find(organization_id)
    capture_session = organization.capture_sessions.find(capture_session_id)
    return unless capture_session.latest_transcript&.completed?
    return if capture_session.minute_records.exists?

    Notification.publish!(
      organization:,
      users: [ capture_session.created_by, *organization.governance_notification_recipients ],
      notification_type: "transcript_review_reminder",
      message: "Review the transcript and confirm the governance record for #{capture_session.title_for_display}.",
      source: capture_session
    )
  end
end
