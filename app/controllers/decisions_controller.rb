class DecisionsController < ApplicationController
  before_action :set_decision, only: %i[show edit update refresh_status]
  before_action :prepare_form_collections, only: %i[new create edit update]
  before_action :require_governance_management!, except: %i[index show]

  def index
    @decisions = current_organization.decisions
      .includes(:meeting, :group, :creator, :decision_approvals)
      .with_group(params[:group_id])
      .with_status(params[:status])
      .from_date(parse_date(params[:from]))
      .to_date(parse_date(params[:to]))
      .reverse_chronologically
    @groups = settings_resolver.governance_groups
  end

  def show
    @action_item = current_organization.action_items.new(decision: @decision, due_on: Date.current + 7.days)
  end

  def new
    @decision = current_organization.decisions.new(
      proposed_on: Date.current,
      meeting_id: params[:meeting_id],
      group_id: params[:group_id]
    )
  end

  def create
    @decision = current_organization.decisions.new(decision_params.merge(creator: current_member))
    save_decision(@decision, success_notice: "Decision recorded.", failure_view: :new)
  end

  def edit
  end

  def update
    @decision.assign_attributes(decision_params)
    save_decision(@decision, success_notice: "Decision updated.", failure_view: :edit)
  end

  def refresh_status
    @decision.refresh_status!
    redirect_to @decision, notice: "Decision status refreshed."
  end

  private
    def set_decision
      @decision = current_organization.decisions.includes(:decision_approvals, :action_items, :meeting, :group, :creator, document_links: { document: [ :document_type, :document_category, current_version: { file_attachment: :blob } ] }).find(params[:id])
    end

    def prepare_form_collections
      @meetings = current_organization.meetings.reverse_chronologically
      @groups = settings_resolver.governance_groups
      @approvers = current_organization.members.active.alphabetically
    end

    def decision_params
      params.expect(decision: [ :meeting_id, :group_id, :title, :summary, :proposed_on, :requires_general_meeting ])
    end

    def parse_date(value)
      return if value.blank?

      Date.parse(value.to_s)
    rescue Date::Error
      nil
    end

    def save_decision(decision, success_notice:, failure_view:)
      Decision.transaction do
        decision.save!
        decision.sync_approvers!(params.dig(:decision, :approver_ids))
      end

      redirect_to decision, notice: success_notice
    rescue ActiveRecord::RecordInvalid => error
      merge_nested_record_errors_into(decision, error.record)
      render failure_view, status: :unprocessable_entity
    end

    def merge_nested_record_errors_into(record, failing_record)
      return if failing_record == record

      failing_record.errors.full_messages.each do |message|
        record.errors.add(:base, message)
      end
    end
end
