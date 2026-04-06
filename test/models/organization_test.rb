require "test_helper"

class OrganizationTest < ActiveSupport::TestCase
  test "creating an organization provisions default operational roles" do
    organization = Organization.create!(
      name: "West Harbour Volunteers",
      slug: "west-harbour-volunteers",
      timezone: "Pacific/Auckland",
      primary_contact_email: "admin@westharbourvolunteers.org.nz"
    )

    assert_equal OperationalRoleDefinition::DEFAULTS.size, organization.operational_role_definitions.count
    assert_equal OperationalRoleDefinition::DEFAULTS.map { |role| role[:name] }, organization.operational_role_definitions.ordered.pluck(:name)
  end

  test "creating an organization provisions core membership classes role definitions and groups" do
    organization = Organization.create!(
      name: "South Harbour Volunteers",
      slug: "south-harbour-volunteers",
      timezone: "Pacific/Auckland",
      primary_contact_email: "admin@southharbourvolunteers.org.nz"
    )

    assert_equal MembershipClass::DEFAULTS.map { |membership_class| membership_class[:code] }, organization.membership_classes.ordered.pluck(:code)
    assert_equal RoleDefinition::DEFAULTS.map { |role_definition| role_definition[:code] }, organization.role_definitions.ordered.pluck(:code)
    assert_equal Group::DEFAULTS.map { |group| group[:code] }, organization.groups.ordered.pluck(:code)
  end

  test "creating an organization provisions the annual report document type" do
    organization = Organization.create!(
      name: "East Harbour Volunteers",
      slug: "east-harbour-volunteers",
      timezone: "Pacific/Auckland",
      primary_contact_email: "admin@eastharbourvolunteers.org.nz"
    )

    assert_includes organization.document_types.ordered.pluck(:code), "annual_report"
    assert_includes organization.document_types.ordered.pluck(:code), "financial_report"
  end
end
