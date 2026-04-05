class MeetingRecordingsController < ApplicationController
  before_action :set_capture_session
  before_action :set_meeting_recording, only: :destroy

  def create
    recording = @capture_session.meeting_recordings.new(
      organization: current_organization,
      uploaded_by: current_member,
      source_kind: params.dig(:meeting_recording, :source_kind).presence || "uploaded",
      recorded_at: Time.current,
      audio: params.dig(:meeting_recording, :audio)
    )

    if recording.save
      redirect_to @capture_session, notice: "Audio added to the capture."
    else
      redirect_to @capture_session, alert: recording.errors.full_messages.to_sentence
    end
  end

  def destroy
    @meeting_recording.destroy!
    redirect_to @capture_session, notice: "Audio removed."
  end

  private
    def set_capture_session
      scope = current_member.can_manage_governance? ? current_organization.capture_sessions : current_organization.capture_sessions.owned_by(current_member)
      @capture_session = scope.find(params[:capture_session_id])
    end

    def set_meeting_recording
      @meeting_recording = @capture_session.meeting_recordings.find(params[:id])
    end
end
