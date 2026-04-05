class DisputesController < ApplicationController
  before_action :require_governance_management!
  before_action :set_dispute, only: %i[show edit update send_step_reminder]

  def index
    @disputes = current_organization.disputes.includes(:created_by, :dispute_decision).with_status(params[:status]).searching(params[:query]).latest
  end

  def show
    @dispute_party = @dispute.dispute_parties.new
    @dispute_step = @dispute.dispute_steps.new(created_by: current_member)
    @dispute_decision = @dispute.dispute_decision || @dispute.build_dispute_decision
  end

  def new
    @dispute = current_organization.disputes.new(created_by: current_member)
  end

  def create
    @dispute = current_organization.disputes.new(dispute_params.merge(created_by: current_member))

    if @dispute.save
      redirect_to @dispute, notice: "Dispute opened."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @dispute.update(dispute_params)
      redirect_to @dispute, notice: "Dispute updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def send_step_reminder
    @dispute.queue_step_reminder!(requested_by: current_member)
    redirect_to @dispute, notice: "Dispute step reminders queued."
  rescue ActiveRecord::RecordInvalid
    redirect_to @dispute, alert: @dispute.errors.full_messages.to_sentence
  end

  private
    def set_dispute
      @dispute = current_organization.disputes.find(params[:id])
    end

    def dispute_params
      params.expect(dispute: [ :title, :summary, :status, :opened_at, :closed_at, :source_type, :source_id ])
    end
end
