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
