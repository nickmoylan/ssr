class UpdatesController < ApplicationController
  before_action :set_update, only: %i[show edit update preview publish]
  before_action :prepare_form_collections, only: %i[new create edit update]
  before_action :require_communications_management!, except: %i[index show]
  before_action :ensure_editable!, only: %i[edit update publish]

  def index
    @updates = available_updates
      .includes(:publisher, :communication_template, :update_audiences, :update_deliveries)
      .reverse_chronologically
    @draft_update_count = can_manage_communications? ? current_organization.updates.draft.count : nil
    @published_update_count = available_updates.published.count
    @last_sent_update = current_organization.last_sent_update
    @stale_updates = current_organization.update_stale?
  end

  def show
  end

  def new
    @update = current_organization.updates.new
    apply_template_to(@update)
    sync_audience(@update)
  end

  def create
    @update = current_organization.updates.new(update_params)
    apply_template_to(@update)
    save_update(@update, success_notice: "Update drafted.", failure_view: :new)
  end

  def edit
  end

  def update
    @update.assign_attributes(update_params)
    apply_template_to(@update)
    save_update(@update, success_notice: "Update saved.", failure_view: :edit)
  end

  def preview
  end

  def publish
    delivery_report = @update.publish!(publisher: current_member, send_email: send_email?)

    if send_email? && delivery_report.failed?
      message = if delivery_report.all_failed?
        "Update published, but email delivery failed for every recipient. Review the delivery log."
      else
        "Update published, but some email deliveries failed. Review the delivery log."
      end

      redirect_to @update, alert: message
    else
      notice = send_email? ? "Update published and emailed to #{delivery_report.sent_count} recipients." : "Update published without email."
      redirect_to @update, notice:
    end
  rescue ActiveRecord::RecordInvalid
    prepare_form_collections
    flash.now[:alert] = @update.errors.full_messages.to_sentence if @update.errors.any?
    render :edit, status: :unprocessable_entity
  end

  private
    def set_update
      @update = available_updates
        .includes(:publisher, :communication_template, :update_audiences, update_deliveries: :member)
        .find(params[:id])
    end

    def prepare_form_collections
      @communication_templates = current_organization.communication_templates.active.ordered
      @groups = settings_resolver.available_groups
    end

    def update_params
      params.expect(update: [ :communication_template_id, :title, :subject, :body ])
    end

    def apply_template_to(update)
      template = selected_template(update)
      template&.apply_to(update)
    end

    def selected_template(update)
      template_id = update.communication_template_id.presence || params[:template_id].presence
      return if template_id.blank?

      current_organization.communication_templates.find_by(id: template_id)
    end

    def sync_audience(update)
      kind = selected_audience_kind
      group_id = selected_group_id

      update.update_audiences.destroy_all
      return if kind.blank?

      update.update_audiences.build(
        organization: current_organization,
        kind:,
        group_id:
      )
    end

    def save_update(update, success_notice:, failure_view:)
      Update.transaction do
        sync_audience(update)
        update.save!
      end

      redirect_to update, notice: success_notice
    rescue ActiveRecord::RecordInvalid
      render failure_view, status: :unprocessable_entity
    end

    def selected_audience_kind
      params.dig(:update, :audience_kind).presence || @update&.audience&.kind
    end

    def selected_group_id
      params.dig(:update, :group_id).presence || @update&.audience&.group_id
    end

    def send_email?
      params[:send_email] == "1"
    end

    def ensure_editable!
      return if @update.draft?

      redirect_to @update, alert: "Published updates cannot be changed."
    end

    def available_updates
      can_manage_communications? ? current_organization.updates : current_organization.updates.published
    end
end
