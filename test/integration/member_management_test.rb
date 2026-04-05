require "test_helper"

class MemberManagementTest < ActionDispatch::IntegrationTest
  test "chair creates a member with groups and roles" do
    sign_in_as members(:chair)

    assert_difference -> { Member.count } do
      post members_path, params: {
        member: {
          first_name: "Tama",
          last_name: "Ngata",
          email: "tama@example.org.nz",
          phone: "021 555 0111",
          status: "active",
          notes: "Joined through the beach cleanup drive.",
          password: "password123",
          password_confirmation: "password123",
          membership_class_id: membership_classes(:volunteer_member).id,
          group_ids: [ groups(:events).id.to_s ],
          role_definition_ids: [ role_definitions(:committee_role).id.to_s ],
          officer_role_definition_ids: []
        }
      }
    end

    member = Member.order(:id).last
    assert_redirected_to member_path(member)
    assert_equal "Volunteer Member", member.membership_class.name
    assert_equal [ "Events" ], member.groups.pluck(:name)
    assert_equal [ "Committee Member" ], member.role_definitions.pluck(:name)
  end

  test "member create rolls back when role assignment is invalid" do
    sign_in_as members(:chair)

    assert_no_difference -> { Member.count } do
      post members_path, params: {
        member: {
          first_name: "Broken",
          last_name: "Assignment",
          email: "broken@example.org.nz",
          status: "active",
          password: "password123",
          password_confirmation: "password123",
          role_definition_ids: [ "999999" ]
        }
      }
    end

    assert_response :unprocessable_entity
  end

  test "member update rolls back when nested assignment is invalid" do
    sign_in_as members(:chair)

    patch member_path(members(:volunteer)), params: {
      member: {
        first_name: "Updated",
        last_name: members(:volunteer).last_name,
        email: members(:volunteer).email,
        status: members(:volunteer).status,
        role_definition_ids: [ "999999" ]
      }
    }

    assert_response :unprocessable_entity
    assert_equal "Aria", members(:volunteer).reload.first_name
  end
end
