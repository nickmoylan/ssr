class RosterAssignmentsController < ApplicationController
  before_action :set_operational_event
  before_action :set_roster_assignment, only: %i[update accept decline]
  before_action :require_roster_management!, only: %i[create update]
  before_action :require_assignment_member!, only: %i[accept decline]

  def create
    assignment = @operational_event.roster_assignments.new(roster_assignment_params)

    if assignment.save
      redirect_to @operational_event, notice: "Roster assignment added."
    else
      redirect_to @operational_event, alert: assignment.errors.full_messages.to_sentence
    end
  end

  def update
    if @roster_assignment.update(roster_assignment_params)
      redirect_to @operational_event, notice: "Roster assignment updated."
    else
      redirect_to @operational_event, alert: @roster_assignment.errors.full_messages.to_sentence
    end
  end

  def accept
    @roster_assignment.accept!
    redirect_to @operational_event, notice: "Assignment accepted."
  end

  def decline
    @roster_assignment.decline!
    redirect_to @operational_event, notice: "Assignment declined."
  end

  private
    def set_operational_event
      @operational_event = current_organization.operational_events.find(params[:operational_event_id])
    end

    def set_roster_assignment
      @roster_assignment = @operational_event.roster_assignments.find(params[:id])
    end

    def require_assignment_member!
      return if @roster_assignment.member == current_member

      redirect_to @operational_event, alert: "You can only respond to your own assignments."
    end

    def roster_assignment_params
      params.expect(
        roster_assignment: [
          :operational_role_definition_id,
          :member_id,
          :status,
          :note
        ]
      )
    end
end
