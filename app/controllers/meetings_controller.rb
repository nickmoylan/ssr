class MeetingsController < ApplicationController
  before_action :set_meeting, only: %i[show edit update]
  before_action :prepare_form_collections, only: %i[new create edit update]
  before_action :require_governance_management!, except: %i[index show]

  def index
    @meetings = current_organization.meetings
      .includes(:decisions, :action_items, :group)
      .with_group(params[:group_id])
      .with_status(params[:status])
      .with_kind(params[:meeting_kind])
      .from_date(parse_date(params[:from]))
      .to_date(parse_date(params[:to]))
      .reverse_chronologically
    @groups = settings_resolver.governance_groups
  end

  def show
    @decisions = @meeting.decisions.reverse_chronologically
    @action_items = @meeting.action_items.alphabetically
    @capture_sessions = @meeting.capture_sessions.includes(:meeting_transcripts, :minute_records).latest
    @minute_records = @meeting.minute_records.includes(:approved_by_meeting, :approval_decision, :created_by)
    @agenda_item = AgendaItem.new(meeting: @meeting, position: @meeting.agenda_items.count + 1)
    @minute_entry = MinuteEntry.new(
      meeting: @meeting,
      organization: current_organization,
      position: @meeting.minute_entries.count + 1,
      section_type: "discussion"
    )
    @meeting_attendance = MeetingAttendance.new(meeting: @meeting, organization: current_organization, present: true)
    @agm_checklist = @meeting.agm_checklist || @meeting.build_agm_checklist
    @meeting_link = @meeting.meeting_link || @meeting.build_meeting_link(
      provider: settings_resolver.default_meeting_provider,
      status: "active"
    )
    @meeting_provider_status = settings_resolver.provider_status(@meeting_link.provider)
    @groups = settings_resolver.governance_groups
    @members = current_organization.members.active.alphabetically
    @agenda_reference_options = agenda_reference_options
  end

  def new
    default_meeting_kind = settings_resolver.meeting_type_options.find { |(_label, value)| value == "committee" }&.last || settings_resolver.meeting_type_options.first&.last || "committee"
    @meeting = current_organization.meetings.new(held_on: Date.current, status: "scheduled", meeting_kind: default_meeting_kind)
  end

  def create
    @meeting = current_organization.meetings.new(meeting_params)

    if @meeting.save
      redirect_to @meeting, notice: "Meeting created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @meeting.update(meeting_params)
      redirect_to @meeting, notice: "Meeting updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private
    def set_meeting
      @meeting = current_organization.meetings.includes(
        :group,
        :agenda_items,
        minute_entries: [ :decision, :action_item ],
        meeting_attendances: [ :member, :proxy_for_member ],
        document_links: { document: [ :document_type, :document_category, current_version: { file_attachment: :blob } ] }
      ).find(params[:id])
    end

    def meeting_params
      params.expect(meeting: [ :title, :held_on, :location, :status, :notes, :group_id, :meeting_kind, :quorum_override ])
    end

    def prepare_form_collections
      @groups = settings_resolver.governance_groups
    end

    def agenda_reference_options
      [
        [ "No linked record", "" ],
        *[
          @meeting.decisions.reverse_chronologically.map { |decision| [ "Decision · #{decision.title}", "Decision:#{decision.id}" ] },
          @meeting.action_items.alphabetically.map { |action_item| [ "Action item · #{action_item.title}", "ActionItem:#{action_item.id}" ] },
          @meeting.documents.latest.select { |document| document.visible_to?(current_member) }.map { |document| [ "Document · #{document.title}", "Document:#{document.id}" ] }
        ].flatten(1)
      ]
    end

    def parse_date(value)
      return if value.blank?

      Date.parse(value.to_s)
    rescue Date::Error
      nil
    end
end
