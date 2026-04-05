class MeetingAttendancesController < ApplicationController
  before_action :require_governance_management!
  before_action :set_meeting
  before_action :set_meeting_attendance, only: %i[update destroy]

  def create
    @meeting_attendance = @meeting.meeting_attendances.new(meeting_attendance_params.merge(organization: current_organization))

    if @meeting_attendance.save
      redirect_to @meeting, notice: "Attendance updated."
    else
      redirect_to @meeting, alert: @meeting_attendance.errors.full_messages.to_sentence
    end
  end

  def update
    if @meeting_attendance.update(meeting_attendance_params)
      redirect_to @meeting, notice: "Attendance updated."
    else
      redirect_to @meeting, alert: @meeting_attendance.errors.full_messages.to_sentence
    end
  end

  def destroy
    @meeting_attendance.destroy!
    redirect_to @meeting, notice: "Attendance entry removed."
  end

  private
    def set_meeting
      @meeting = current_organization.meetings.find(params[:meeting_id])
    end

    def set_meeting_attendance
      @meeting_attendance = @meeting.meeting_attendances.find(params[:id])
    end

    def meeting_attendance_params
      params.expect(meeting_attendance: [ :member_id, :proxy_for_member_id, :present, :notes ])
    end
end
