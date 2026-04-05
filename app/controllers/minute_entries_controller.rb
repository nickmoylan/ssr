class MinuteEntriesController < ApplicationController
  before_action :require_governance_management!
  before_action :set_meeting
  before_action :set_minute_entry, only: %i[update destroy]

  def create
    @minute_entry = @meeting.minute_entries.new(minute_entry_params.merge(organization: current_organization))

    if @minute_entry.save
      redirect_to @meeting, notice: "Minute entry added."
    else
      redirect_to @meeting, alert: @minute_entry.errors.full_messages.to_sentence
    end
  end

  def update
    if @minute_entry.update(minute_entry_params)
      redirect_to @meeting, notice: "Minute entry updated."
    else
      redirect_to @meeting, alert: @minute_entry.errors.full_messages.to_sentence
    end
  end

  def destroy
    @minute_entry.destroy!
    redirect_to @meeting, notice: "Minute entry removed."
  end

  private
    def set_meeting
      @meeting = current_organization.meetings.find(params[:meeting_id])
    end

    def set_minute_entry
      @minute_entry = @meeting.minute_entries.find(params[:id])
    end

    def minute_entry_params
      params.expect(minute_entry: [ :content, :position, :section_type, :decision_id, :action_item_id ])
    end
end
