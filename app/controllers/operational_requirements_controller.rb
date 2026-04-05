class OperationalRequirementsController < ApplicationController
  before_action :require_roster_management!
  before_action :set_operational_event
  before_action :set_operational_requirement, only: :update

  def create
    requirement = @operational_event.operational_requirements.new(operational_requirement_params)

    if requirement.save
      redirect_to @operational_event, notice: "Role requirement added."
    else
      redirect_to @operational_event, alert: requirement.errors.full_messages.to_sentence
    end
  end

  def update
    if @operational_requirement.update(operational_requirement_params)
      redirect_to @operational_event, notice: "Role requirement updated."
    else
      redirect_to @operational_event, alert: @operational_requirement.errors.full_messages.to_sentence
    end
  end

  private
    def set_operational_event
      @operational_event = current_organization.operational_events.find(params[:operational_event_id])
    end

    def set_operational_requirement
      @operational_requirement = @operational_event.operational_requirements.find(params[:id])
    end

    def operational_requirement_params
      params.expect(
        operational_requirement: [
          :operational_role_definition_id,
          :required_count
        ]
      )
    end
end
