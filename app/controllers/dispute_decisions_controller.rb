class DisputeDecisionsController < ApplicationController
  before_action :require_governance_management!
  before_action :set_dispute

  def create
    @dispute_decision = @dispute.build_dispute_decision(dispute_decision_params.merge(decided_by: current_member))

    if @dispute_decision.save
      redirect_to @dispute, notice: "Dispute outcome recorded."
    else
      redirect_to @dispute, alert: @dispute_decision.errors.full_messages.to_sentence
    end
  end

  def update
    @dispute_decision = @dispute.dispute_decision

    if @dispute_decision.update(dispute_decision_params.merge(decided_by: current_member))
      redirect_to @dispute, notice: "Dispute outcome updated."
    else
      redirect_to @dispute, alert: @dispute_decision.errors.full_messages.to_sentence
    end
  end

  private
    def set_dispute
      @dispute = current_organization.disputes.find(params[:dispute_id])
    end

    def dispute_decision_params
      params.expect(dispute_decision: [ :decided_at, :outcome, :rationale, :notes ])
    end
end
