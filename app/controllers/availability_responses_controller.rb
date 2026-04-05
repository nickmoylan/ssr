class AvailabilityResponsesController < ApplicationController
  before_action :set_operational_event
  before_action :require_relevant_member!

  def create
    persist_response
  end

  def update
    persist_response
  end

  private
    def set_operational_event
      @operational_event = current_organization.operational_events.find(params[:operational_event_id])
    end

    def require_relevant_member!
      return if @operational_event.relevant_members.exists?(current_member.id)

      redirect_to @operational_event, alert: "You are not part of the response group for this event."
    end

    def persist_response
      response = @operational_event.availability_response_for(current_member)
      response.assign_attributes(availability_response_params)

      if response.save
        redirect_to @operational_event, notice: "Availability saved."
      else
        redirect_to @operational_event, alert: response.errors.full_messages.to_sentence
      end
    end

    def availability_response_params
      params.expect(
        availability_response: [
          :status,
          :notes
        ]
      )
    end
end
