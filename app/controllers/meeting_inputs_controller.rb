class MeetingInputsController < ApplicationController
  before_action :set_capture_session
  before_action :set_meeting_input, only: %i[update destroy]

  def create
    meeting_input = @capture_session.meeting_inputs.new(meeting_input_params)
    meeting_input.organization = current_organization
    meeting_input.captured_by = current_member

    if meeting_input.save
      redirect_to @capture_session, notice: "Quick note saved."
    else
      redirect_to @capture_session, alert: meeting_input.errors.full_messages.to_sentence
    end
  end

  def update
    if @meeting_input.update(meeting_input_params)
      redirect_to @capture_session, notice: "Quick note updated."
    else
      redirect_to @capture_session, alert: @meeting_input.errors.full_messages.to_sentence
    end
  end

  def destroy
    @meeting_input.destroy!
    redirect_to @capture_session, notice: "Quick note removed."
  end

  private
    def set_capture_session
      scope = current_member.can_manage_governance? ? current_organization.capture_sessions : current_organization.capture_sessions.owned_by(current_member)
      @capture_session = scope.find(params[:capture_session_id])
    end

    def set_meeting_input
      @meeting_input = @capture_session.meeting_inputs.find(params[:id])
    end

    def meeting_input_params
      params.expect(meeting_input: [ :content, :input_kind, :captured_at, :position ])
    end
end
