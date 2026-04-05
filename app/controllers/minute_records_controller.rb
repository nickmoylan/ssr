class MinuteRecordsController < ApplicationController
  before_action :set_minute_record, only: %i[show edit update circulate approve correct]
  before_action :require_governance_management!, except: :show
  before_action :set_approval_meetings, only: %i[show edit]

  def show
    @minute_versions = @minute_record.meeting.minute_records.order(version_number: :desc)
  end

  def edit
    @correction_mode = params[:correction] == "1"
  end

  def update
    if @minute_record.update(minute_record_params)
      redirect_to @minute_record, notice: "Minutes updated."
    else
      @correction_mode = false
      render :edit, status: :unprocessable_entity
    end
  end

  def circulate
    @minute_record.circulate!
    Notification.publish!(
      organization: current_organization,
      users: current_organization.governance_notification_recipients,
      notification_type: "approvals_required",
      message: "#{@minute_record.title} is ready for approval.",
      source: @minute_record
    )
    MinuteApprovalReminderJob.set(wait: settings_resolver.default_reminder_window_days.days).perform_later(current_organization.id, @minute_record.id)
    redirect_to @minute_record, notice: "Minutes circulated for approval."
  end

  def approve
    approval_meeting_id = params.require(:minute_record).fetch(:approved_by_meeting_id).presence
    if approval_meeting_id.blank?
      redirect_to @minute_record, alert: "Choose the meeting that approved these minutes."
      return
    end

    approval_meeting = current_organization.meetings.find(approval_meeting_id)
    @minute_record.approve!(approved_by_meeting: approval_meeting, approved_by_member: current_member)
    redirect_to @minute_record, notice: "Minutes approved."
  end

  def correct
    corrected = @minute_record.create_correction!(minute_record_params.to_h.merge(correction_reason: params.dig(:minute_record, :correction_reason)), created_by: current_member)
    redirect_to corrected, notice: "Corrected minutes version created."
  rescue ActiveRecord::RecordInvalid => error
    @correction_mode = true
    flash.now[:alert] = error.record.errors.full_messages.to_sentence
    render :edit, status: :unprocessable_entity
  end

  private
    def set_minute_record
      @minute_record = current_organization.minute_records.includes(:meeting, :capture_session, :created_by, :approved_by_meeting, :approval_decision, :corrected_from).find(params[:id])
    end

    def set_approval_meetings
      @approval_meetings = current_organization.meetings.where.not(id: @minute_record.meeting_id).reverse_chronologically
    end

    def minute_record_params
      params.expect(minute_record: [ :title, :summary, :discussion_text, :decisions_text, :actions_text, :correction_reason ])
    end
end
