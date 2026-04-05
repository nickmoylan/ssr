require "test_helper"

class DecisionTest < ActiveSupport::TestCase
  test "refresh_status switches to approved when all approvals are approved" do
    decision = decisions(:agm_timeline)

    decision_approvals(:secretary_pending).approve!

    assert_equal "approved", decision.reload.status
    assert decision.decided_on.present?
  end
end
