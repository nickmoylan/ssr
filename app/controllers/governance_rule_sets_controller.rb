class GovernanceRuleSetsController < ApplicationController
  before_action :require_settings_management!
  before_action :set_governance_rule_set

  def show
    @rules = @governance_rule_set.governance_rules.includes(:source_clause).ordered_for_review
  end

  def update
    if @governance_rule_set.active?
      redirect_to @governance_rule_set, alert: "Active rule sets are read-only. Upload a new constitution to create a reviewed replacement."
      return
    end

    GovernanceRule.transaction do
      rule_params.each do |rule_id, attributes|
        rule = @governance_rule_set.governance_rules.find(rule_id)
        rule.update!(
          title: attributes[:title],
          value_json: parse_value_json(attributes[:value_json]),
          status: attributes[:status].presence || "overridden"
        )
      end
    end

    redirect_to @governance_rule_set, notice: "Rule review saved."
  rescue JSON::ParserError => error
    @governance_rule_set.errors.add(:base, "Rule values must be valid JSON: #{error.message}")
    @rules = @governance_rule_set.governance_rules.includes(:source_clause).ordered_for_review
    render :show, status: :unprocessable_entity
  rescue ActiveRecord::RecordInvalid => error
    @governance_rule_set.errors.add(:base, error.record.errors.full_messages.to_sentence)
    @rules = @governance_rule_set.governance_rules.includes(:source_clause).ordered_for_review
    render :show, status: :unprocessable_entity
  end

  def activate
    @governance_rule_set.confirm_and_activate!
    redirect_to dashboard_path, notice: "Governance rules are now active for #{current_organization.name}."
  end

  private
    def set_governance_rule_set
      @governance_rule_set = current_organization.governance_rule_sets.includes(:governance_rules).find(params[:id])
    end

    def rule_params
      params.fetch(:governance_rules, ActionController::Parameters.new).permit!.to_h
    end

    def parse_value_json(raw_value)
      JSON.parse(raw_value.presence || "{}")
    end
end
