require "test_helper"

class GovernanceRuleSetTest < ActiveSupport::TestCase
  test "cannot activate an incomplete rule set" do
    organization = organizations(:harbour)
    incomplete_rule_set = organization.governance_rule_sets.create!(
      version_label: "Incomplete draft",
      derived_on: Date.current,
      active: false
    )
    incomplete_rule_set.governance_rules.create!(
      rule_type: "meeting_type",
      code: "committee",
      title: "Committee meeting",
      value_json: {
        label: "Committee meeting",
        meeting_kind: "committee"
      },
      confidence: 0.5,
      status: "proposed"
    )

    error = assert_raises ActiveRecord::RecordInvalid do
      incomplete_rule_set.confirm_and_activate!
    end

    assert_includes error.record.errors[:base].to_sentence, "Rule set is incomplete"
    refute incomplete_rule_set.reload.active?
  end

  test "ensure_core_rules backfills missing quorum rules for existing active rule sets" do
    rule_set = governance_rule_sets(:harbour_active_rules)
    rule_set.governance_rules.where(rule_type: "quorum_rule", code: %w[special_general subcommittee]).destroy_all

    assert_nil rule_set.quorum_for("special_general")
    assert_nil rule_set.quorum_for("subcommittee")

    rule_set.ensure_core_rules!

    assert_equal 8, rule_set.reload.quorum_for("special_general")
    assert_equal 2, rule_set.quorum_for("subcommittee")
    assert_equal "confirmed", rule_set.governance_rules.find_by!(rule_type: "quorum_rule", code: "special_general").status
    assert_equal "confirmed", rule_set.governance_rules.find_by!(rule_type: "quorum_rule", code: "subcommittee").status
  end

  test "ensure_core_rules normalizes escalation rule conditions for existing rule sets" do
    rule_set = governance_rule_sets(:harbour_active_rules)
    escalation_rule = rule_set.governance_rules.find_by!(rule_type: "decision_escalation_rule", code: "general_meeting")

    escalation_rule.update!(value_json: { "escalation_target" => "general_meeting" })
    assert_nil escalation_rule.reload.value_json["meeting_kinds"]
    assert_nil escalation_rule.value_json["group_kinds"]

    rule_set.ensure_core_rules!

    assert rule_set.decision_requires_general_meeting?(meeting_kind: "subcommittee", group: groups(:fundraising_subcommittee))
    assert_equal [ "subcommittee" ], escalation_rule.reload.value_json["meeting_kinds"]
    assert_equal [ "subcommittee" ], escalation_rule.value_json["group_kinds"]
  end
end
