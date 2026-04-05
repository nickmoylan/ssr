require "test_helper"

class RoleDefinitionManagementTest < ActionDispatch::IntegrationTest
  test "role definitions page shows local title and canonical meaning mapping" do
    sign_in_as members(:chair)

    get settings_role_definitions_path

    assert_response :success
    assert_includes response.body, "President"
    assert_includes response.body, "President → Chair"
    assert_includes response.body, "Always show the local title"
  end

  test "chair can create a local title mapped to a canonical role" do
    sign_in_as members(:chair)

    assert_difference -> { RoleDefinition.count } do
      post settings_role_definitions_path, params: {
        role_definition: {
          name: "Chairperson",
          code: "chairperson",
          canonical_kind: "chair",
          category: "governance",
          officer_role: "1",
          sort_order: "25",
          appointable: "1",
          active: "1"
        }
      }
    end

    role_definition = RoleDefinition.order(:id).last
    assert_redirected_to settings_role_definitions_path
    assert_equal "Chairperson", role_definition.name
    assert_equal "chair", role_definition.canonical_kind
  end
end
