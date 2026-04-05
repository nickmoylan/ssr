require "test_helper"

class ActionItemTest < ActiveSupport::TestCase
  test "overdue detects open items past due" do
    assert action_items(:agm_notice).overdue?
    refute action_items(:venue_booking).overdue?
  end
end
