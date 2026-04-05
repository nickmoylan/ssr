require "test_helper"

class AssociationValidationTest < ActiveSupport::TestCase
  test "decision approval handles missing associations without raising" do
    approval = DecisionApproval.new(organization: organizations(:harbour))

    refute approval.valid?
    assert approval.errors[:decision].present?
    assert approval.errors[:approver].present?
  end

  test "membership handles missing associations without raising" do
    membership = Membership.new(organization: organizations(:harbour))

    refute membership.valid?
    assert membership.errors[:member].present?
    assert membership.errors[:membership_class].present?
  end

  test "role assignment handles missing associations without raising" do
    assignment = RoleAssignment.new(organization: organizations(:harbour))

    refute assignment.valid?
    assert assignment.errors[:member].present?
    assert assignment.errors[:role_definition].present?
  end

  test "officer appointment handles missing associations without raising" do
    appointment = OfficerAppointment.new(organization: organizations(:harbour))

    refute appointment.valid?
    assert appointment.errors[:member].present?
    assert appointment.errors[:role_definition].present?
  end

  test "group membership handles missing associations without raising" do
    membership = GroupMembership.new(organization: organizations(:harbour))

    refute membership.valid?
    assert membership.errors[:member].present?
    assert membership.errors[:group].present?
  end

  test "cross-organisation validation messages use organisation spelling" do
    other_organization = Organization.create!(
      name: "South Coast Volunteers",
      slug: "south-coast-validation",
      timezone: "Pacific/Auckland"
    )
    outsider = other_organization.members.create!(
      first_name: "Tui",
      last_name: "West",
      email: "tui@southcoast.org.nz",
      status: "active",
      password: "password123",
      password_confirmation: "password123"
    )

    action_item = ActionItem.new(
      organization: organizations(:harbour),
      owner: outsider,
      title: "Check localisation",
      due_on: Date.current,
      status: "open"
    )

    refute action_item.valid?
    assert_includes action_item.errors[:owner], "must belong to the same organisation"
  end
end
