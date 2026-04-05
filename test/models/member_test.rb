require "test_helper"

class MemberTest < ActiveSupport::TestCase
  test "chair can manage members" do
    assert members(:chair).can_manage_members?
  end

  test "general volunteer cannot manage members" do
    refute members(:volunteer).can_manage_members?
  end
end
