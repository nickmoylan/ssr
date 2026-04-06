class BackfillIncompleteActiveGovernanceRuleSets < ActiveRecord::Migration[8.1]
  def up
    GovernanceRuleSet.active_only.find_each(&:ensure_core_rules!)
  end

  def down
    # Keep backfilled governance rules in place so active rule sets remain valid.
  end
end
