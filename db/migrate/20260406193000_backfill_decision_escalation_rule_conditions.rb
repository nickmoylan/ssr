class BackfillDecisionEscalationRuleConditions < ActiveRecord::Migration[8.1]
  class MigrationGovernanceRule < ApplicationRecord
    self.table_name = "governance_rules"
  end

  def up
    MigrationGovernanceRule.where(rule_type: "decision_escalation_rule", code: "general_meeting").find_each do |rule|
      value = (rule.value_json || {}).deep_stringify_keys
      next if value["meeting_kinds"].present? && value["group_kinds"].present?

      rule.update!(
        value_json: value.reverse_merge(
          "escalation_target" => "general_meeting",
          "meeting_kinds" => [ "subcommittee" ],
          "group_kinds" => [ "subcommittee" ]
        )
      )
    end
  end

  def down
    MigrationGovernanceRule.where(rule_type: "decision_escalation_rule", code: "general_meeting").find_each do |rule|
      value = (rule.value_json || {}).deep_stringify_keys.except("meeting_kinds", "group_kinds")
      rule.update!(value_json: value)
    end
  end
end
