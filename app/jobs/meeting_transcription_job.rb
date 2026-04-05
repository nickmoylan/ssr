class MeetingTranscriptionJob < ApplicationJob
  queue_as :default

  def perform(organization_id, meeting_transcript_id)
    organization = Organization.find(organization_id)
    transcript = organization.meeting_transcripts.find(meeting_transcript_id)

    transcript.update!(status: "processing", error_message: nil)

    payload = Ai::MeetingTranscriber.new(organization:).call(recording: transcript.meeting_recording)

    transcript.update!(
      status: "completed",
      content: payload.fetch("text"),
      raw_payload_json: payload,
      transcribed_at: Time.current
    )

    Notification.publish!(
      organization:,
      users: [ transcript.capture_session.created_by, *organization.governance_notification_recipients ],
      notification_type: "transcript_ready",
      message: "Transcript is ready for #{transcript.capture_session.title_for_display}.",
      source: transcript.capture_session
    )

    TranscriptReviewReminderJob.set(wait: organization.settings_resolver.default_reminder_window_days.days).perform_later(organization.id, transcript.capture_session.id)
  rescue StandardError => error
    transcript&.update(status: "failed", error_message: error.message)
    SystemError.capture!(
      error:,
      module_name: "governance.transcription",
      severity: "error",
      organization:,
      source: transcript&.capture_session,
      context: { meeting_transcript_id:, capture_session_id: transcript&.capture_session_id }
    )
    Notification.publish!(
      organization:,
      users: [ transcript&.capture_session&.created_by ].compact,
      notification_type: "transcript_failed",
      message: "Transcript failed for #{transcript&.capture_session&.title_for_display || 'the selected capture'}.",
      source: transcript&.capture_session
    ) if organization
    raise
  end
end
