class OperationalEventsController < ApplicationController
  before_action :set_operational_event, only: %i[show edit update request_availability send_assignment_notifications send_reminders]
  before_action :prepare_form_collections, only: %i[new create edit update]
  before_action :require_roster_management!, except: %i[index show]

  def index
    @operational_events = current_organization.operational_events
      .includes(:group, :operational_requirements, :availability_responses, roster_assignments: [ :member, :operational_role_definition ])
      .reverse_chronological
  end

  def show
    prepare_show_state
  end

  def new
    @operational_event = current_organization.operational_events.new(status: "draft")
  end

  def create
    @operational_event = current_organization.operational_events.new(operational_event_params)

    if @operational_event.save
      redirect_to @operational_event, notice: "Event created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @operational_event.update(operational_event_params)
      redirect_to @operational_event, notice: "Event updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def request_availability
    @operational_event.request_availability!(requested_by: current_member)
    redirect_to @operational_event, notice: "Availability requests queued."
  rescue ActiveRecord::RecordInvalid => error
    redirect_to @operational_event, alert: error.record.errors.full_messages.to_sentence
  end

  def send_assignment_notifications
    @operational_event.send_assignment_notifications!(requested_by: current_member)
    redirect_to @operational_event, notice: "Assignment notifications queued."
  rescue ActiveRecord::RecordInvalid => error
    redirect_to @operational_event, alert: error.record.errors.full_messages.to_sentence
  end

  def send_reminders
    @operational_event.send_reminders!(requested_by: current_member)
    redirect_to @operational_event, notice: "Roster reminders queued."
  rescue ActiveRecord::RecordInvalid => error
    redirect_to @operational_event, alert: error.record.errors.full_messages.to_sentence
  end

  private
    def set_operational_event
      @operational_event = current_organization.operational_events
        .includes(:group, operational_requirements: :operational_role_definition, availability_responses: :member, roster_assignments: [ :member, :operational_role_definition ], document_links: { document: [ :document_type, :document_category, current_version: { file_attachment: :blob } ] })
        .find(params[:id])
    end

    def prepare_form_collections
      @groups = settings_resolver.available_groups
    end

    def prepare_show_state
      @required_role_definitions = @operational_event.operational_requirements
        .ordered
        .map(&:operational_role_definition)
      @available_requirement_role_definitions = settings_resolver.available_operational_role_definitions
        .where.not(id: @required_role_definitions.map(&:id))
      @operational_requirement = @operational_event.operational_requirements.new(required_count: 1)
      @roster_assignment = @operational_event.roster_assignments.new(status: "assigned")
      @availability_response = @operational_event.availability_response_for(current_member) if @operational_event.relevant_members.exists?(current_member.id)
      @availability_responses = @operational_event.availability_responses.includes(:member).sort_by { |response| [ response.member.last_name, response.member.first_name ] }
      @roster_assignments = @operational_event.roster_assignments.includes(:member, :operational_role_definition).sort_by do |assignment|
        [ assignment.operational_role_definition.sort_order, assignment.operational_role_definition.name, assignment.member.last_name, assignment.member.first_name ]
      end
      @member_assignments = @operational_event.assignments_for(current_member)
      @available_members = @operational_event.members_with_positive_availability
      @gap_rows = @operational_event.gap_rows
      @availability_counts = AvailabilityResponse::STATUSES.index_with do |status|
        @operational_event.availability_responses.count { |response| response.status == status }
      end
    end

    def operational_event_params
      params.expect(
        operational_event: [
          :title,
          :event_type,
          :starts_at,
          :ends_at,
          :status,
          :group_id,
          :notes
        ]
      )
    end
end
