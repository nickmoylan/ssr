class AgendaItemsController < ApplicationController
  before_action :require_governance_management!
  before_action :set_meeting
  before_action :set_agenda_item, only: %i[update destroy]

  def create
    @agenda_item = @meeting.agenda_items.new(agenda_item_params)

    if @agenda_item.save
      redirect_to @meeting, notice: "Agenda item added."
    else
      redirect_to @meeting, alert: @agenda_item.errors.full_messages.to_sentence
    end
  end

  def update
    if @agenda_item.update(agenda_item_params)
      redirect_to @meeting, notice: "Agenda item updated."
    else
      redirect_to @meeting, alert: @agenda_item.errors.full_messages.to_sentence
    end
  end

  def destroy
    @agenda_item.destroy!
    redirect_to @meeting, notice: "Agenda item removed."
  end

  private
    def set_meeting
      @meeting = current_organization.meetings.find(params[:meeting_id])
    end

    def set_agenda_item
      @agenda_item = @meeting.agenda_items.find(params[:id])
    end

    def agenda_item_params
      params.expect(agenda_item: [ :title, :description, :position, :linked_reference ]).tap do |attributes|
        linked_type, linked_id = attributes.delete(:linked_reference).to_s.split(":")
        attributes[:linked_type] = linked_type.presence
        attributes[:linked_id] = linked_id.presence
      end
    end
end
