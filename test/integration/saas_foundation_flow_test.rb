require "test_helper"

class SaasFoundationFlowTest < ActionDispatch::IntegrationTest
  test "registration form defaults to a generic timezone" do
    get new_registration_path

    assert_response :success
    assert_select "select#organization_timezone option[selected][value=?]", "UTC"
  end

  test "registration creates a new workspace and sends the admin to onboarding" do
    assert_difference -> { User.count } => 1, -> { Organization.count } => 1, -> { OrganizationMembership.count } => 1, -> { Member.count } => 1 do
      post registration_path, params: {
        user: {
          name: "Alex Morgan",
          email: "alex@example.org",
          password: "password123",
          password_confirmation: "password123"
        },
        organization: {
          name: "River Paddlers",
          legal_name: "River Paddlers Incorporated",
          slug: "river-paddlers",
          timezone: "Pacific/Auckland",
          primary_contact_email: "admin@riverpaddlers.org",
          primary_contact_phone: "+64 21 555 0110"
        }
      }
    end

    organization = Organization.order(:id).last
    membership = OrganizationMembership.order(:id).last

    assert_redirected_to onboarding_path
    follow_redirect!
    assert_response :success
    assert_includes response.body, "Set up River Paddlers"
    assert_includes response.body, "Upload constitution"
    assert_includes response.body, "Core setup"
    assert_equal "org_admin", membership.role
    assert_equal organization.id, membership.organization_id
    assert membership.member.present?
    assert_equal MembershipClass::DEFAULTS.size, organization.membership_classes.count
    assert_equal RoleDefinition::DEFAULTS.size, organization.role_definitions.count
    assert_equal Group::DEFAULTS.size, organization.groups.count
  end

  test "onboarding can derive review and activate a governance rule set for a non SSR organization" do
    organization, member = create_org_admin_workspace!(
      org_name: "Community Garden Trust",
      legal_name: "Community Garden Trust",
      slug: "community-garden-trust",
      email: "garden.admin@example.org"
    )
    sign_in_as member

    get onboarding_path
    assert_response :success
    assert_includes response.body, "Set up Community Garden Trust"

    post constitution_documents_path, params: {
      context: "onboarding",
      constitution_document: {
        version_label: "Garden constitution 2026",
        effective_on: "2026-01-01",
        document: fixture_file_upload("constitution.txt", "text/plain")
      }
    }

    rule_set = organization.governance_rule_sets.latest.first
    frequency_rule = rule_set.governance_rules.find_by!(rule_type: "meeting_frequency_rule", code: "committee")
    voting_rule = rule_set.governance_rules.find_by!(rule_type: "membership_rule", code: "voting_financial_required")

    assert_redirected_to governance_rule_set_path(rule_set)
    assert_equal "Garden constitution 2026", rule_set.version_label
    assert_equal false, rule_set.active?

    patch governance_rule_set_path(rule_set), params: {
      governance_rules: {
        frequency_rule.id.to_s => {
          title: frequency_rule.title,
          value_json: frequency_rule.value_json.merge("frequency_days" => 45).to_json,
          status: "confirmed"
        },
        voting_rule.id.to_s => {
          title: voting_rule.title,
          value_json: voting_rule.value_json.merge("financial_required" => false).to_json,
          status: "confirmed"
        }
      }
    }

    assert_redirected_to governance_rule_set_path(rule_set)

    patch activate_governance_rule_set_path(rule_set)

    assert_redirected_to dashboard_path
    assert_equal rule_set.id, organization.reload.active_governance_rule_set.id
    assert_equal 45, organization.settings_resolver.committee_meeting_frequency_days
    assert_equal false, organization.settings_resolver.financial_membership_required_for_voting?

    follow_redirect!
    assert_response :success
    assert_includes response.body, "Community Garden Trust"
    refute_includes response.body, "Harbour Volunteers"
  end

  test "onboarding distinguishes the active constitution from a pending upload" do
    organization, member = create_org_admin_workspace!(
      org_name: "Harbour Garden Club",
      legal_name: "Harbour Garden Club",
      slug: "harbour-garden-club",
      email: "garden.club.admin@example.org"
    )
    sign_in_as member

    active_constitution = organization.constitution_documents.create!(
      version_label: "Club constitution 2025",
      effective_on: Date.new(2025, 1, 1),
      document: fixture_file_upload("constitution.txt", "text/plain")
    )
    active_rule_set = clone_active_rule_set_for!(organization, "Club baseline rules")
    active_rule_set.update!(constitution_document: active_constitution)

    post constitution_documents_path, params: {
      context: "onboarding",
      constitution_document: {
        version_label: "Club constitution 2026",
        effective_on: "2026-01-01",
        document: fixture_file_upload("constitution.txt", "text/plain")
      }
    }

    get onboarding_path

    assert_response :success
    assert_includes response.body, "Constitution state"
    assert_includes response.body, "Pending review"
    assert_includes response.body, "Active constitution"
    assert_includes response.body, "Club constitution 2025"
    assert_includes response.body, "Pending upload"
    assert_includes response.body, "Club constitution 2026"
  end

  test "switching organizations changes the current workspace and preserves isolation" do
    second_org = Organization.create!(
      name: "Coastal Rowers",
      legal_name: "Coastal Rowers Society",
      slug: "coastal-rowers",
      timezone: "Pacific/Auckland",
      primary_contact_email: "admin@coastalrowers.org"
    )
    second_member = second_org.members.create!(
      user: users(:chair_user),
      first_name: "Mere",
      last_name: "Rangi",
      email: "mere+coastal@example.org",
      status: "active",
      financial_status: "financial",
      notes: "Secondary organisation administrator."
    )
    second_membership = users(:chair_user).organization_memberships.create!(
      organization: second_org,
      member: second_member,
      role: "org_admin",
      active: true,
      invited_at: Time.current,
      accepted_at: Time.current
    )
    clone_active_rule_set_for!(second_org, "Coastal baseline rules")
    second_org.meetings.create!(
      title: "Coastal governance check-in",
      held_on: Date.current,
      location: "Shed",
      status: "scheduled",
      meeting_kind: "committee"
    )

    sign_in_as users(:chair_user)

    patch switch_organization_membership_path(second_membership)
    assert_redirected_to dashboard_path
    follow_redirect!

    assert_response :success
    assert_includes response.body, "Coastal Rowers Society"
    assert_includes response.body, "Coastal governance check-in"
    refute_includes response.body, meetings(:april_committee).title

    get meeting_path(meetings(:april_committee))
    assert_response :not_found

    patch switch_organization_membership_path(organization_memberships(:chair_membership))
    assert_redirected_to dashboard_path
    follow_redirect!

    assert_includes response.body, "Harbour Volunteers Incorporated"
    assert_includes response.body, meetings(:april_committee).title
  end

  test "non admin users are not redirected into onboarding they cannot access" do
    organization = Organization.create!(
      name: "Boardwalk Friends",
      legal_name: "Boardwalk Friends Society",
      slug: "boardwalk-friends",
      timezone: "Pacific/Auckland",
      primary_contact_email: "admin@boardwalkfriends.org"
    )
    user = User.create!(
      name: "Jordan Member",
      email: "jordan.member@example.org",
      password: "password123",
      password_confirmation: "password123",
      active: true
    )
    member = organization.members.create!(
      user: user,
      first_name: "Jordan",
      last_name: "Member",
      email: user.email,
      status: "active",
      financial_status: "financial"
    )
    user.organization_memberships.create!(
      organization: organization,
      member: member,
      role: "member",
      active: true,
      invited_at: Time.current,
      accepted_at: Time.current
    )

    post session_path, params: {
      email: user.email,
      password: "password123"
    }

    assert_redirected_to dashboard_path
    follow_redirect!
    assert_response :success
    assert_includes response.body, "This workspace is still being set up"
    refute_includes response.body, "Set up Boardwalk Friends"
  end

  test "switching to an unconfigured organization as a non admin stays on the dashboard" do
    second_org = Organization.create!(
      name: "Harbour Trail Helpers",
      legal_name: "Harbour Trail Helpers Society",
      slug: "harbour-trail-helpers",
      timezone: "Pacific/Auckland",
      primary_contact_email: "admin@harbourtrailhelpers.org"
    )
    second_member = second_org.members.create!(
      user: users(:volunteer_user),
      first_name: "Tui",
      last_name: "Volunteer",
      email: "tui+trail@example.org",
      status: "active",
      financial_status: "financial"
    )
    second_membership = users(:volunteer_user).organization_memberships.create!(
      organization: second_org,
      member: second_member,
      role: "member",
      active: true,
      invited_at: Time.current,
      accepted_at: Time.current
    )

    sign_in_as users(:volunteer_user)

    patch switch_organization_membership_path(second_membership)
    assert_redirected_to dashboard_path
    follow_redirect!

    assert_response :success
    assert_includes response.body, "Harbour Trail Helpers"
    assert_includes response.body, "This workspace is still being set up"
    refute_includes response.body, "Set up Harbour Trail Helpers"
  end

  test "switching organizations rejects memberships whose attached member is archived" do
    archived_org = Organization.create!(
      name: "Northern Paddlers",
      legal_name: "Northern Paddlers Incorporated",
      slug: "northern-paddlers",
      timezone: "Pacific/Auckland",
      primary_contact_email: "admin@northernpaddlers.org"
    )
    archived_member = archived_org.members.create!(
      user: users(:chair_user),
      first_name: "Mere",
      last_name: "Rangi",
      email: "mere+northern@example.org",
      status: "archived",
      financial_status: "financial",
      notes: "Archived in secondary organisation."
    )
    archived_membership = users(:chair_user).organization_memberships.new(
      organization: archived_org,
      member: archived_member,
      role: "org_admin",
      active: true,
      invited_at: Time.current,
      accepted_at: Time.current
    )
    archived_membership.save!(validate: false)

    sign_in_as users(:chair_user)

    patch switch_organization_membership_path(archived_membership)
    assert_response :not_found

    get dashboard_path
    assert_response :success
    assert_includes response.body, "Harbour Volunteers Incorporated"
    refute_includes response.body, "Northern Paddlers Incorporated"
  end

  test "active rule sets are read only" do
    sign_in_as members(:chair)

    active_rule_set = organizations(:harbour).active_governance_rule_set
    quorum_rule = active_rule_set.governance_rules.find_by!(rule_type: "quorum_rule", code: "committee")

    patch governance_rule_set_path(active_rule_set), params: {
      governance_rules: {
        quorum_rule.id.to_s => {
          title: "Changed live quorum",
          value_json: quorum_rule.value_json.merge("count" => 99).to_json,
          status: "overridden"
        }
      }
    }

    assert_redirected_to governance_rule_set_path(active_rule_set)
    follow_redirect!

    assert_includes response.body, "Active rule sets are read-only"
    assert_equal "Committee quorum", quorum_rule.reload.title
    assert_equal 2, quorum_rule.value_json["count"]
    assert_equal "confirmed", quorum_rule.status
  end

  test "active rule set page links to the linked constitution record" do
    sign_in_as members(:chair)

    constitution_document = organizations(:harbour).constitution_documents.create!(
      version_label: "Current constitution",
      effective_on: Date.current,
      document: fixture_file_upload("constitution.txt", "text/plain")
    )
    rule_set = organizations(:harbour).active_governance_rule_set
    rule_set.update!(constitution_document: constitution_document)

    get governance_rule_set_path(rule_set)

    assert_response :success
    assert_select "a[href=?]", constitution_document_path(constitution_document), text: "Open constitution"
  end

  test "sign in rejects a user with no usable active organization membership" do
    user = User.create!(
      name: "Broken Membership",
      email: "broken.membership@example.org",
      password: "password123",
      password_confirmation: "password123",
      active: true
    )
    organization = Organization.create!(
      name: "Broken Org",
      legal_name: "Broken Org Incorporated",
      slug: "broken-org",
      timezone: "Pacific/Auckland",
      primary_contact_email: "admin@broken.org"
    )
    membership = user.organization_memberships.new(
      organization: organization,
      role: "org_admin",
      active: true,
      invited_at: Time.current,
      accepted_at: Time.current
    )
    membership.save!(validate: false)

    post session_path, params: {
      email: user.email,
      password: "password123"
    }

    assert_response :unprocessable_entity
    assert_nil session[:user_id]
  end

  private
    def create_org_admin_workspace!(org_name:, legal_name:, slug:, email:)
      organization = Organization.create!(
        name: org_name,
        legal_name: legal_name,
        slug: slug,
        timezone: "Pacific/Auckland",
        primary_contact_email: email
      )
      user = User.create!(
        name: "#{org_name} Admin",
        email: email,
        password: "password123",
        password_confirmation: "password123",
        active: true
      )
      member = organization.members.create!(
        user: user,
        first_name: org_name.split.first,
        last_name: "Admin",
        email: email,
        status: "active",
        financial_status: "financial",
        notes: "Primary organisation administrator."
      )
      user.organization_memberships.create!(
        organization: organization,
        member: member,
        role: "org_admin",
        active: true,
        invited_at: Time.current,
        accepted_at: Time.current
      )

      [ organization, member ]
    end

    def clone_active_rule_set_for!(organization, version_label)
      source_rule_set = organizations(:harbour).active_governance_rule_set
      organization.governance_rule_sets.create!(
        version_label: version_label,
        active: true,
        derived_on: Date.current
      ).tap do |rule_set|
        source_rule_set.governance_rules.find_each do |rule|
          rule_set.governance_rules.create!(
            rule_type: rule.rule_type,
            code: rule.code,
            title: rule.title,
            value_json: rule.value_json,
            confidence: rule.confidence,
            status: rule.status
          )
        end
      end
    end
end
