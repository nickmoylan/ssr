class ComplianceActionsController < ApplicationController
  before_action :require_governance_management!
  before_action :set_finding

  def create
    action_item = nil

    ActionItem.transaction do
      action_item = current_organization.action_items.create!(
        title: action_item_params[:title],
        details: action_item_params[:details],
        owner_id: action_item_params[:owner_id],
        due_on: action_item_params[:due_on],
        status: "open"
      )

      current_organization.compliance_actions.create!(
        compliance_finding: @finding,
        action_item:
      )
    end

    redirect_to @finding, notice: "Compliance action created."
  rescue ActiveRecord::RecordInvalid => error
    redirect_to @finding, alert: error.record.errors.full_messages.to_sentence
  end

  private
    def set_finding
      @finding = current_organization.compliance_findings.find(params[:compliance_finding_id])
    end

    def action_item_params
      params.expect(action_item: [ :title, :details, :owner_id, :due_on ])
    end
end
