class ActionItemsController < ApplicationController
  before_action :set_action_item, only: %i[show edit update complete]
  before_action :prepare_form_collections, only: %i[new create edit update]
  before_action :require_governance_management!, except: %i[index show]

  def index
    @action_items = current_organization.action_items
      .includes(:owner, :decision, :meeting, :group)
      .with_group(params[:group_id])
      .with_status(params[:status])
      .due_from(parse_date(params[:from]))
      .due_to(parse_date(params[:to]))
      .alphabetically
    @groups = settings_resolver.governance_groups
  end

  def show
  end

  def new
    @action_item = current_organization.action_items.new(
      decision_id: params[:decision_id],
      meeting_id: params[:meeting_id],
      group_id: params[:group_id],
      due_on: Date.current + 7.days,
      owner: current_organization.members.active.alphabetically.first
    )
  end

  def create
    @action_item = current_organization.action_items.new(action_item_params)

    if @action_item.save
      redirect_to @action_item, notice: "Action item created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @action_item.update(action_item_params)
      redirect_to @action_item, notice: "Action item updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def complete
    unless current_member.can_manage_governance? || @action_item.owner == current_member
      redirect_back fallback_location: @action_item, alert: "You do not have permission for that."
      return
    end

    @action_item.mark_done!
    redirect_back fallback_location: @action_item, notice: "Action marked done."
  end

  private
    def set_action_item
      @action_item = current_organization.action_items.includes(:owner, :meeting, :decision, :group, document_links: { document: [ :document_type, :document_category, current_version: { file_attachment: :blob } ] }).find(params[:id])
    end

    def prepare_form_collections
      @owners = current_organization.members.active.alphabetically
      @meetings = current_organization.meetings.reverse_chronologically
      @decisions = current_organization.decisions.reverse_chronologically
      @groups = settings_resolver.governance_groups
    end

    def action_item_params
      params.expect(action_item: [ :meeting_id, :decision_id, :group_id, :owner_id, :title, :details, :status, :due_on ])
    end

    def parse_date(value)
      return if value.blank?

      Date.parse(value.to_s)
    rescue Date::Error
      nil
    end
end
