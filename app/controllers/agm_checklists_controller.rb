class AgmChecklistsController < ApplicationController
  before_action :require_governance_management!
  before_action :set_meeting

  def edit
    @agm_checklist = @meeting.agm_checklist || @meeting.build_agm_checklist
  end

  def update
    @agm_checklist = @meeting.agm_checklist || @meeting.build_agm_checklist

    if @agm_checklist.update(agm_checklist_params)
      redirect_to @meeting, notice: "AGM checklist updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private
    def set_meeting
      @meeting = current_organization.meetings.find(params[:meeting_id])
    end

    def agm_checklist_params
      params.expect(agm_checklist: [ :conflicts_summary_generated ])
    end
end
