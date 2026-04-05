class DecisionApprovalsController < ApplicationController
  before_action :set_decision_approval

  def approve
    return unless ensure_approval_access!

    @decision_approval.approve!
    redirect_to decision_path(@decision_approval.decision), notice: "Approval recorded."
  end

  def reject
    return unless ensure_approval_access!

    @decision_approval.reject!
    redirect_to decision_path(@decision_approval.decision), notice: "Decision rejected."
  end

  private
    def set_decision_approval
      @decision_approval = current_organization.decision_approvals.includes(:decision).find(params[:id])
    end

    def ensure_approval_access!
      return true if current_member == @decision_approval.approver || current_member.can_manage_governance?

      redirect_back fallback_location: decision_path(@decision_approval.decision), alert: "You do not have permission for that."
      false
    end
end
