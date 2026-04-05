class MeetingTranscriptsController < ApplicationController
  before_action :set_capture_session
  before_action :set_meeting_transcript, only: %i[edit update retry]

  def create
    @meeting_transcript = @capture_session.create_manual_transcript!(content: meeting_transcript_params.fetch(:content))

    Notification.publish!(
      organization: current_organization,
      users: [ @capture_session.created_by, *current_organization.governance_notification_recipients ],
      notification_type: "transcript_ready",
      message: "Transcript is ready for #{@capture_session.title_for_display}.",
      source: @capture_session
    )

    redirect_to @capture_session, notice: "Transcript saved for review."
  rescue ActiveRecord::RecordInvalid => error
    redirect_to @capture_session, alert: error.record.errors.full_messages.to_sentence
  end

  def edit
  end

  def update
    if @meeting_transcript.update(meeting_transcript_params)
      redirect_to @capture_session, notice: "Transcript updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def retry
    @meeting_transcript.retry!
    redirect_to @capture_session, notice: "Transcript retry queued."
  rescue ActiveRecord::RecordInvalid => error
    redirect_to @capture_session, alert: error.record.errors.full_messages.to_sentence
  end

  private
    def set_capture_session
      scope = current_member.can_manage_governance? ? current_organization.capture_sessions : current_organization.capture_sessions.owned_by(current_member)
      @capture_session = scope.find(params[:capture_session_id])
    end

    def set_meeting_transcript
      @meeting_transcript = @capture_session.meeting_transcripts.find(params[:id])
    end

    def meeting_transcript_params
      params.expect(meeting_transcript: [ :content ])
    end
end
