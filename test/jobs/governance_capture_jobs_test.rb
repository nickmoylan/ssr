require "test_helper"

class GovernanceCaptureJobsTest < ActiveJob::TestCase
  include ActionDispatch::TestProcess::FixtureFile

  def with_stubbed_constructor(klass, replacement)
    singleton = class << klass; self; end
    singleton.alias_method :__codex_original_new, :new
    singleton.define_method(:new) { |*| replacement }
    yield
  ensure
    singleton.alias_method :new, :__codex_original_new
    singleton.remove_method :__codex_original_new
  end

  test "meeting transcription job stores transcript and enqueues review reminder" do
    capture_session = organizations(:harbour).capture_sessions.create!(
      created_by: members(:chair),
      title: "Audio capture",
      started_at: Time.current,
      status: "synced"
    )
    recording = organizations(:harbour).meeting_recordings.create!(
      capture_session:,
      uploaded_by: members(:chair),
      source_kind: "uploaded",
      audio: fixture_file_upload("constitution.txt", "audio/webm")
    )
    transcript = organizations(:harbour).meeting_transcripts.create!(
      capture_session:,
      meeting_recording: recording,
      status: "pending"
    )

    transcriber = Object.new
    def transcriber.call(recording:)
      { "text" => "Transcript text from the uploaded recording.", "provider" => "openai" }
    end

    with_stubbed_constructor(Ai::MeetingTranscriber, transcriber) do
      assert_difference -> { SolidQueue::Job.count }, 1 do
        MeetingTranscriptionJob.perform_now(organizations(:harbour).id, transcript.id)
      end
    end

    assert_equal "completed", transcript.reload.status
    assert_equal "Transcript text from the uploaded recording.", transcript.content
    assert Notification.exists?(notification_type: "transcript_ready", source: capture_session)
  end

  test "meeting transcription job fails honestly and records the error" do
    capture_session = organizations(:harbour).capture_sessions.create!(
      created_by: members(:chair),
      title: "Broken audio capture",
      started_at: Time.current,
      status: "synced"
    )
    recording = organizations(:harbour).meeting_recordings.create!(
      capture_session:,
      uploaded_by: members(:chair),
      source_kind: "uploaded",
      audio: fixture_file_upload("constitution.txt", "audio/webm")
    )
    transcript = organizations(:harbour).meeting_transcripts.create!(
      capture_session:,
      meeting_recording: recording,
      status: "pending"
    )

    transcriber = Object.new
    def transcriber.call(recording:)
      raise Ai::UnavailableError, "Provider key missing."
    end

    assert_raises(Ai::UnavailableError) do
      with_stubbed_constructor(Ai::MeetingTranscriber, transcriber) do
        MeetingTranscriptionJob.perform_now(organizations(:harbour).id, transcript.id)
      end
    end

    assert_equal "failed", transcript.reload.status
    assert_equal "Provider key missing.", transcript.error_message
    assert Notification.exists?(notification_type: "transcript_failed", source: capture_session)
    assert SystemError.exists?(module_name: "governance.transcription")
  end

  test "transcript review reminder creates a notification when review is still pending" do
    capture_session = organizations(:harbour).capture_sessions.create!(
      created_by: members(:chair),
      title: "Review pending capture",
      started_at: Time.current,
      status: "synced"
    )
    recording = organizations(:harbour).meeting_recordings.create!(
      capture_session:,
      uploaded_by: members(:chair),
      source_kind: "uploaded",
      audio: fixture_file_upload("constitution.txt", "audio/webm")
    )
    organizations(:harbour).meeting_transcripts.create!(
      capture_session:,
      meeting_recording: recording,
      status: "completed",
      content: "Ready to review."
    )

    original_count = Notification.count

    TranscriptReviewReminderJob.perform_now(organizations(:harbour).id, capture_session.id)

    assert_operator Notification.count, :>, original_count
    assert Notification.exists?(notification_type: "transcript_review_reminder", source: capture_session)
  end

  test "minute approval reminder creates a notification for circulated minutes" do
    minute_record = organizations(:harbour).minute_records.create!(
      meeting: meetings(:april_committee),
      created_by: members(:chair),
      title: "Circulated minutes",
      state: "circulated",
      circulated_at: Time.current
    )

    expected_notifications = organizations(:harbour).governance_notification_recipients.count

    assert_difference -> { Notification.count }, expected_notifications do
      MinuteApprovalReminderJob.perform_now(organizations(:harbour).id, minute_record.id)
    end

    assert Notification.exists?(notification_type: "minutes_approval_reminder", source: minute_record)
  end

  test "captured action reminder notifies the owner when the action is overdue" do
    capture_session = organizations(:harbour).capture_sessions.create!(
      created_by: members(:chair),
      title: "Captured governance meeting",
      meeting: meetings(:april_committee),
      started_at: Time.current,
      status: "synced"
    )
    action_item = organizations(:harbour).action_items.create!(
      meeting: meetings(:april_committee),
      owner: members(:secretary),
      title: "Follow up on captured action",
      details: "Close the overdue item from the captured meeting.",
      due_on: Date.yesterday,
      status: "open"
    )

    assert_difference -> { Notification.count }, 1 do
      CapturedActionReminderJob.perform_now(organizations(:harbour).id, action_item.id)
    end

    assert Notification.exists?(notification_type: "overdue_action_reminder", source: action_item)
  end
end
