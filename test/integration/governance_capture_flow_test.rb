require "test_helper"

class GovernanceCaptureFlowTest < ActionDispatch::IntegrationTest
  test "chair can create a synced capture session with raw notes" do
    sign_in_as members(:chair)
    expected_notifications = organizations(:harbour).governance_notification_recipients.count

    assert_difference -> { CaptureSession.count } => 1, -> { MeetingInput.count } => 1, -> { Notification.count } => expected_notifications do
      post capture_sessions_path, params: {
        capture_session: {
          title: "Saturday AGM capture",
          meeting_id: meetings(:april_committee).id,
          started_at: Time.current.iso8601,
          ended_at: 30.minutes.from_now.iso8601,
          draft_notes: "Opened with quorum confirmed. Decision: adopt the volunteer budget."
        }
      }
    end

    capture_session = CaptureSession.order(:id).last
    assert_redirected_to capture_session_path(capture_session)
    assert_equal "synced", capture_session.reload.status
    assert_equal 1, capture_session.meeting_inputs.count
    assert Notification.exists?(notification_type: "meeting_captured", source: capture_session)
  end

  test "chair can confirm ai meeting reconstruction into meeting minutes decisions and actions" do
    sign_in_as members(:chair)

    capture_session = organizations(:harbour).capture_sessions.create!(
      created_by: members(:chair),
      title: "Harbour working capture",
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
      content: "The committee agreed to hold the AGM in May and asked the secretary to circulate the final notice by Friday."
    )

    ai_run = organizations(:harbour).ai_runs.create!(
      user: members(:chair),
      assistant_name: "meeting_reconstructor",
      context_type: "CaptureSession",
      context_id: capture_session.id,
      input_payload: {},
      output_payload: {
        "meeting" => {
          "title" => "May AGM planning session",
          "held_on" => Date.current.to_s,
          "location" => "Clubrooms",
          "meeting_kind" => "committee"
        },
        "minutes" => {
          "title" => "Minutes for May AGM planning session",
          "summary" => "The committee confirmed the AGM timing and assigned the final notice follow-up.",
          "discussion_text" => "Members reviewed readiness, quorum, and the final pack.",
          "decisions_text" => "Proceed with the AGM timing and supporting papers.",
          "actions_text" => "Secretary to circulate the final notice."
        },
        "decisions" => [
          { "title" => "Proceed with AGM timing", "summary" => "The committee confirmed the AGM date and preparation plan." }
        ],
        "actions" => [
          {
            "title" => "Circulate final AGM notice",
            "details" => "Send the final AGM notice and supporting documents.",
            "owner_id" => members(:secretary).id.to_s,
            "due_on" => (Date.current + 3.days).to_s
          }
        ]
      }
    )

    assert_difference -> { Meeting.count } => 1, -> { MinuteRecord.count } => 1, -> { Decision.count } => 1, -> { ActionItem.count } => 1, -> { MinuteEntry.count } => 3, -> { Notification.count } => 1 do
      patch ai_run_path(ai_run), params: {
        ai_run: {
          meeting: {
            title: "May AGM planning session",
            held_on: Date.current.to_s,
            location: "Clubrooms",
            meeting_kind: "committee"
          },
          minutes: {
            title: "Minutes for May AGM planning session",
            summary: "The committee confirmed the AGM timing and assigned the final notice follow-up.",
            discussion_text: "Members reviewed readiness, quorum, and the final pack.",
            decisions_text: "Proceed with the AGM timing and supporting papers.",
            actions_text: "Secretary to circulate the final notice."
          },
          decisions: {
            "0" => {
              title: "Proceed with AGM timing",
              summary: "The committee confirmed the AGM date and preparation plan."
            }
          },
          actions: {
            "0" => {
              title: "Circulate final AGM notice",
              details: "Send the final AGM notice and supporting documents.",
              owner_id: members(:secretary).id.to_s,
              due_on: (Date.current + 3.days).to_s
            }
          }
        }
      }
    end

    assert_redirected_to capture_session_path(capture_session)
    assert ai_run.reload.accepted?
    assert_equal "May AGM planning session", capture_session.reload.meeting.title
    assert_equal "draft", capture_session.meeting.current_minute_record.state
    assert Notification.exists?(notification_type: "action_assigned", source: ActionItem.order(:id).last)
  end

  test "minutes can be circulated approved and corrected with preserved history" do
    sign_in_as members(:chair)

    approving_meeting = organizations(:harbour).meetings.create!(
      title: "May committee meeting",
      held_on: Date.current + 14.days,
      location: "Clubrooms",
      status: "scheduled",
      meeting_kind: "committee",
      notes: "Approval meeting"
    )

    minute_record = organizations(:harbour).minute_records.create!(
      meeting: meetings(:april_committee),
      created_by: members(:chair),
      title: "Minutes for April committee",
      summary: "Initial draft summary.",
      discussion_text: "Discussion details.",
      decisions_text: "Decision notes.",
      actions_text: "Action notes."
    )

    expected_notifications = organizations(:harbour).governance_notification_recipients.count

    assert_difference -> { Notification.count } => expected_notifications do
      patch circulate_minute_record_path(minute_record)
    end

    assert_redirected_to minute_record_path(minute_record)
    assert_equal "circulated", minute_record.reload.state

    assert_difference -> { Decision.count } => 1 do
      patch approve_minute_record_path(minute_record), params: {
        minute_record: {
          approved_by_meeting_id: approving_meeting.id
        }
      }
    end

    assert_redirected_to minute_record_path(minute_record)
    assert_equal "approved", minute_record.reload.state
    assert_equal approving_meeting, minute_record.approved_by_meeting

    assert_difference -> { MinuteRecord.count } => 1 do
      post correct_minute_record_path(minute_record), params: {
        minute_record: {
          title: "Minutes for April committee",
          summary: "Corrected summary.",
          discussion_text: "Corrected discussion.",
          decisions_text: "Corrected decision notes.",
          actions_text: "Corrected action notes.",
          correction_reason: "A wording change was needed after approval."
        }
      }
    end

    corrected = MinuteRecord.order(:id).last
    assert_redirected_to minute_record_path(corrected)
    assert_equal "corrected", minute_record.reload.state
    assert_equal minute_record, corrected.corrected_from
    assert_equal "draft", corrected.state
  end

  test "member can mark their notification as read" do
    sign_in_as members(:chair)

    notification = organizations(:harbour).notifications.create!(
      user: members(:chair),
      notification_type: "transcript_ready",
      message: "Transcript is ready for review."
    )

    patch notification_path(notification)

    assert_redirected_to notifications_path
    assert notification.reload.read_at.present?
  end

  test "chair can save a manual transcript when provider transcription is not configured" do
    sign_in_as members(:chair)

    capture_session = organizations(:harbour).capture_sessions.create!(
      created_by: members(:chair),
      title: "Offline harbour meeting",
      started_at: Time.current,
      status: "synced"
    )
    organizations(:harbour).meeting_recordings.create!(
      capture_session:,
      uploaded_by: members(:chair),
      source_kind: "uploaded",
      audio: fixture_file_upload("constitution.txt", "audio/webm")
    )

    original_notifications = Notification.count

    assert_difference -> { MeetingTranscript.count }, 1 do
      post capture_session_meeting_transcripts_path(capture_session), params: {
        meeting_transcript: {
          content: "The chair confirmed the agenda, agreed the working bee date, and asked the secretary to circulate the note."
        }
      }
    end

    transcript = MeetingTranscript.order(:id).last
    assert_redirected_to capture_session_path(capture_session)
    assert_equal "completed", transcript.status
    assert_equal "manual", transcript.provider_name
    assert_equal capture_session.id, transcript.capture_session_id
    assert_operator Notification.count, :>, original_notifications
    assert Notification.exists?(notification_type: "transcript_ready", source: capture_session)
  end

  test "transcribe warns clearly when provider transcription is not configured" do
    sign_in_as members(:chair)

    capture_session = organizations(:harbour).capture_sessions.create!(
      created_by: members(:chair),
      title: "Needs a provider key",
      started_at: Time.current,
      status: "synced"
    )
    organizations(:harbour).meeting_recordings.create!(
      capture_session:,
      uploaded_by: members(:chair),
      source_kind: "uploaded",
      audio: fixture_file_upload("constitution.txt", "audio/webm")
    )

    post transcribe_capture_session_path(capture_session)

    assert_redirected_to capture_session_path(capture_session)
    follow_redirect!
    assert_match "Add a real provider key in Settings before running transcription.", response.body
  end

  test "chair can sync additional notes and audio into an existing capture session" do
    sign_in_as members(:chair)

    capture_session = organizations(:harbour).capture_sessions.create!(
      created_by: members(:chair),
      title: "Existing harbour session",
      started_at: Time.current,
      status: "draft"
    )

    assert_difference -> { capture_session.meeting_inputs.count } => 1, -> { capture_session.meeting_recordings.count } => 1 do
      patch capture_session_path(capture_session), params: {
        capture_session: {
          title: "Existing harbour session",
          started_at: capture_session.started_at.iso8601,
          ended_at: 15.minutes.from_now.iso8601,
          draft_notes: "Confirmed the follow-up roster review and attached the voice memo.",
          audio_source_kind: "uploaded",
          audio_file: fixture_file_upload("constitution.txt", "audio/webm")
        }
      }
    end

    assert_redirected_to capture_session_path(capture_session)
    assert_equal "synced", capture_session.reload.status
    assert_equal "Confirmed the follow-up roster review and attached the voice memo.", capture_session.meeting_inputs.latest.first.content
    assert capture_session.meeting_recordings.latest.first.audio.attached?
  end
end
