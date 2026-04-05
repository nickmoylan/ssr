class DisputeStepsController < ApplicationController
  before_action :require_governance_management!
  before_action :set_dispute
  before_action :set_dispute_step, only: :update

  def create
    @dispute_step = @dispute.dispute_steps.new(dispute_step_params.merge(created_by: current_member))

    if @dispute_step.save
      redirect_to @dispute, notice: "Dispute step recorded."
    else
      redirect_to @dispute, alert: @dispute_step.errors.full_messages.to_sentence
    end
  end

  def update
    if @dispute_step.update(dispute_step_params)
      redirect_to @dispute, notice: "Dispute step updated."
    else
      redirect_to @dispute, alert: @dispute_step.errors.full_messages.to_sentence
    end
  end

  private
    def set_dispute
      @dispute = current_organization.disputes.find(params[:dispute_id])
    end

    def set_dispute_step
      @dispute_step = @dispute.dispute_steps.find(params[:id])
    end

    def dispute_step_params
      params.expect(dispute_step: [ :step_type, :title, :description, :due_on, :status ])
    end
end
