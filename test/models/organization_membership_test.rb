require "test_helper"

class OrganizationMembershipTest < ActiveSupport::TestCase
  test "accepted memberships require an active member" do
    membership = OrganizationMembership.new(
      user: users(:chair_user),
      organization: organizations(:harbour),
      role: "member",
      active: true,
      invited_at: Time.current,
      accepted_at: Time.current
    )

    refute membership.valid?
    assert_includes membership.errors[:member], "must be present and active for an accepted membership"
  end
end
