class CaptureSessionsController < ApplicationController
  before_action :set_capture_session, only: %i[show edit update transcribe]
  before_action :set_meeting_options, only: %i[index new create show edit update]

  def index
    @capture_sessions = available_capture_sessions
      .includes(:meeting, :created_by, :meeting_recordings, :meeting_transcripts, :minute_records)
      .with_status(params[:status])
      .latest
    @draft_capture_session = current_organization.capture_sessions.new(
      created_by: current_member,
      started_at: Time.current,
      status: "draft"
    )
  end

  def new
    @capture_session = current_organization.capture_sessions.new(
      created_by: current_member,
      started_at: Time.current,
      status: "draft"
    )
    @capture_session.assign_attributes(prefill_capture_params)
  end

  def show
    @meeting_input = current_organization.meeting_inputs.new(capture_session: @capture_session, captured_by: current_member)
    @meeting_recording = current_organization.meeting_recordings.new(capture_session: @capture_session, uploaded_by: current_member)
    @latest_transcript = @capture_session.latest_transcript
    @minute_records = @capture_session.minute_records.latest.includes(:meeting, :approved_by_meeting, :approval_decision, :created_by)
  end

  def edit
  end

  def create
    @capture_session = current_organization.capture_sessions.new(capture_session_params.merge(created_by: current_member))

    ActiveRecord::Base.transaction do
      @capture_session.save!
      sync_capture_content!(@capture_session)

      @capture_session.sync_complete!
    end

    notify_capture_created(@capture_session)

    respond_to do |format|
      format.html { redirect_to @capture_session, notice: "Capture saved." }
      format.json { render json: { id: @capture_session.id, redirect_url: capture_session_path(@capture_session), status: @capture_session.status }, status: :created }
    end
  rescue ActiveRecord::RecordInvalid => error
    respond_to do |format|
      format.html do
        flash.now[:alert] = error.record.errors.full_messages.to_sentence
        render :new, status: :unprocessable_entity
      end
      format.json { render json: { errors: error.record.errors.full_messages }, status: :unprocessable_entity }
    end
  end

  def update
    ActiveRecord::Base.transaction do
      @capture_session.update!(capture_session_params)
      sync_capture_content!(@capture_session)
      @capture_session.sync_complete! if sync_payload_present?
    end

    respond_to do |format|
      format.html { redirect_to @capture_session, notice: "Capture updated." }
      format.json { render json: { id: @capture_session.id, redirect_url: capture_session_path(@capture_session), status: @capture_session.status } }
    end
  rescue ActiveRecord::RecordInvalid => error
    if error.record == @capture_session
      respond_to do |format|
        format.html do
          @meeting_input = current_organization.meeting_inputs.new(capture_session: @capture_session, captured_by: current_member)
          @meeting_recording = current_organization.meeting_recordings.new(capture_session: @capture_session, uploaded_by: current_member)
          @latest_transcript = @capture_session.latest_transcript
          @minute_records = @capture_session.minute_records.latest.includes(:meeting, :approved_by_meeting, :approval_decision, :created_by)
          flash.now[:alert] = error.record.errors.full_messages.to_sentence
          render :show, status: :unprocessable_entity
        end
        format.json { render json: { errors: error.record.errors.full_messages }, status: :unprocessable_entity }
      end
    else
      respond_to do |format|
        format.html { redirect_to @capture_session, alert: error.record.errors.full_messages.to_sentence }
        format.json { render json: { errors: error.record.errors.full_messages }, status: :unprocessable_entity }
      end
    end
  end

  def transcribe
    recording = @capture_session.latest_recording

    if recording.blank?
      redirect_to @capture_session, alert: "Add an audio file before requesting transcription."
      return
    end

    if !@capture_session.transcription_ready?
      redirect_to @capture_session, alert: @capture_session.transcription_unavailable_reason
      return
    end

    transcript = recording.queue_transcription!
    redirect_to @capture_session, notice: "Transcript queued. The status will update when processing finishes."
  rescue ActiveRecord::RecordInvalid => error
    redirect_to @capture_session, alert: error.record.errors.full_messages.to_sentence
  end

  private
    def set_capture_session
      @capture_session = available_capture_sessions.find(params[:id])
    end

    def set_meeting_options
      @meetings = current_organization.meetings.reverse_chronologically.limit(50)
    end

    def available_capture_sessions
      current_member.can_manage_governance? ? current_organization.capture_sessions : current_organization.capture_sessions.owned_by(current_member)
    end

    def capture_session_params
      params.expect(capture_session: [ :meeting_id, :title, :status, :started_at, :ended_at, :device_label ])
    end

    def prefill_capture_params
      params.fetch(:capture_session, {}).permit(:meeting_id, :title)
    end

    def sync_capture_content!(capture_session)
      capture_session.record_quick_note!(
        content: params.dig(:capture_session, :draft_notes),
        captured_by: current_member,
        captured_at: capture_session.started_at
      )
      capture_session.attach_audio!(
        file: params.dig(:capture_session, :audio_file),
        uploaded_by: current_member,
        source_kind: params.dig(:capture_session, :audio_source_kind),
        recorded_at: capture_session.started_at
      )
    end

    def sync_payload_present?
      params.dig(:capture_session, :draft_notes).present? || params.dig(:capture_session, :audio_file).present?
    end

    def notify_capture_created(capture_session)
      Notification.publish!(
        organization: current_organization,
        users: current_organization.governance_notification_recipients,
        notification_type: "meeting_captured",
        message: "#{capture_session.created_by.name} synced a new meeting capture for review.",
        source: capture_session
      )
    end
end
