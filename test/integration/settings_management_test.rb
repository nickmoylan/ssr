require "test_helper"

class FutureOrganisationJob < ApplicationJob
  queue_as :default

  def perform(_organization_id, _payload = nil)
  end
end

class SettingsManagementTest < ActionDispatch::IntegrationTest
  setup do
    clear_queue_tables
  end

  test "settings root shows the overview screen with live operational data" do
    sign_in_as members(:chair)

    Settings::SendTestEmailJob.perform_later(
      organizations(:harbour).id,
      members(:chair).email,
      members(:chair).id
    )

    get settings_root_path

    assert_response :success
    assert_includes response.body, "Settings overview"
    assert_includes response.body, "Recent errors"
    assert_includes response.body, "SMTP timeout"
    assert_includes response.body, "Recent jobs"
    assert_includes response.body, "Settings::SendTestEmailJob"
  end

  test "chair can add a membership class in settings and member form uses it" do
    sign_in_as members(:chair)

    assert_difference -> { MembershipClass.count } do
      post settings_membership_classes_path, params: {
        membership_class: {
          name: "Life Member",
          code: "life_member",
          description: "Long-standing member with special recognition.",
          voting_rights: "1",
          eligible_for_office: "1",
          receives_publications: "1",
          system_default: "0",
          active: "1",
          sort_order: "35"
        }
      }
    end

    get new_member_path

    assert_response :success
    assert_includes response.body, "Life Member"
  end

  test "chair can view and update general settings" do
    sign_in_as members(:chair)

    get settings_general_path

    assert_response :success
    assert_includes response.body, "Organisation profile"

    patch settings_general_path, params: {
      organization: {
        name: "Harbour Volunteers Trust",
        legal_name: "Harbour Volunteers Trust Board",
        timezone: "Pacific/Auckland",
        balance_date: "2026-03-31",
        incorporated_society_number: "123456",
        charities_registration_number: "CC12345",
        primary_contact_email: "admin@harbourvolunteers.org.nz",
        primary_contact_phone: "021 000 1234",
        postal_address: "1 Wharf Road, Auckland"
      }
    }

    assert_redirected_to settings_general_path
    organization = organizations(:harbour).reload
    assert_equal "Harbour Volunteers Trust", organization.name
    assert_equal "CC12345", organization.charities_registration_number
  end

  test "invalid general settings render the form with errors" do
    sign_in_as members(:chair)

    patch settings_general_path, params: {
      organization: {
        name: "",
        timezone: "",
        primary_contact_email: "invalid"
      }
    }

    assert_response :unprocessable_entity
    assert_includes response.body, "Organisation profile"
  end

  test "chair can update branding and communication settings" do
    sign_in_as members(:chair)

    patch settings_branding_path, params: {
      branding_setting: {
        display_label: "Harbour Ops",
        short_label: "HVO",
        publication_label: "Pantograph"
      }
    }

    patch settings_communications_path, params: {
      communication_setting: {
        default_sender_name: "Harbour Ops",
        default_sender_email: "hello@harbourops.org.nz",
        default_reply_to_email: "reply@harbourops.org.nz",
        update_warning_threshold_days: "14"
      }
    }

    get dashboard_path

    assert_response :success
    assert_includes response.body, "14 days"
    assert_equal "Pantograph", organizations(:harbour).reload.branding_setting.publication_label
    assert_equal "hello@harbourops.org.nz", organizations(:harbour).communication_setting.default_sender_email
  end

  test "chair can view and update compliance defaults" do
    sign_in_as members(:chair)

    get settings_compliance_path

    assert_response :success
    assert_includes response.body, "Compliance defaults"

    patch settings_compliance_path, params: {
      compliance_setting: {
        governance_review_cycle_months: "9",
        warning_threshold_days: "45",
        incorporated_societies_pack_enabled: "1",
        charities_pack_enabled: "0"
      }
    }

    assert_redirected_to settings_compliance_path
    assert_equal 9, organizations(:harbour).reload.compliance_setting.governance_review_cycle_months
    assert_equal false, organizations(:harbour).compliance_setting.charities_pack_enabled
  end

  test "invalid compliance defaults render the form with errors" do
    sign_in_as members(:chair)

    patch settings_compliance_path, params: {
      compliance_setting: {
        governance_review_cycle_months: "0",
        warning_threshold_days: "0"
      }
    }

    assert_response :unprocessable_entity
    assert_includes response.body, "Compliance defaults"
  end

  test "chair can store an organisation AI provider key through settings" do
    sign_in_as members(:chair)

    patch settings_ai_path, params: {
      ai_setting: {
        provider_name: "openai",
        provider_model: "gpt-4o-mini",
        provider_api_key: "sk-test-123",
        clear_provider_api_key: "0",
        enabled: "1",
        drafting_enabled: "1",
        summaries_enabled: "1",
        analysis_enabled: "1"
      }
    }

    assert_redirected_to settings_ai_path

    ai_setting = organizations(:harbour).reload.ai_setting

    assert ai_setting.provider_api_key_configured?
    assert_equal "sk-test-123", ai_setting.provider_api_key

    get settings_ai_path

    assert_response :success
    assert_includes response.body, "Configured via settings."
  end

  test "chair can create and correct groups through settings" do
    sign_in_as members(:chair)

    assert_difference -> { Group.count } do
      post settings_groups_path, params: {
        group: {
          name: "Restoration team",
          code: "restoration_team",
          kind: "working_group",
          description: "Bush and track restoration volunteers.",
          active: "1",
          sort_order: "55"
        }
      }
    end

    created_group = Group.order(:id).last
    assert_redirected_to settings_groups_path

    patch settings_group_path(created_group), params: {
      group: {
        name: "",
        code: created_group.code,
        kind: created_group.kind,
        description: created_group.description,
        active: "1",
        sort_order: created_group.sort_order
      }
    }

    assert_response :unprocessable_entity
    assert_includes response.body, "Edit group"
  end

  test "document type settings redirect and invalid create stays in the document settings screen" do
    sign_in_as members(:chair)

    get settings_document_types_path

    assert_redirected_to settings_documents_path

    post settings_document_types_path, params: {
      document_type: {
        name: "Duplicate general",
        code: document_types(:general).code,
        description: "Duplicate code to trigger validation.",
        active: "1",
        system_default: "0",
        sort_order: "80"
      }
    }

    assert_response :unprocessable_entity
    assert_includes response.body, "Document types"
  end

  test "document defaults update persists and invalid values stay on the settings page" do
    sign_in_as members(:chair)

    patch settings_documents_path, params: {
      document_setting: {
        default_visibility: "members"
      }
    }

    assert_redirected_to settings_documents_path
    assert_equal "members", organizations(:harbour).reload.document_setting.default_visibility

    patch settings_documents_path, params: {
      document_setting: {
        default_visibility: "private_only"
      }
    }

    assert_response :unprocessable_entity
    assert_includes response.body, "Document defaults"
  end

  test "roster role settings can restore defaults and reject invalid updates" do
    sign_in_as members(:chair)

    operational_role_definitions(:marshal).update!(active: false, name: "Ground marshal")

    post settings_operational_role_definitions_path, params: { restore_defaults: "1" }

    assert_redirected_to settings_operational_role_definitions_path
    assert_equal "Marshal", operational_role_definitions(:marshal).reload.name
    assert operational_role_definitions(:marshal).active?

    patch settings_operational_role_definition_path(operational_role_definitions(:marshal)), params: {
      operational_role_definition: {
        name: "",
        code: operational_role_definitions(:marshal).code,
        description: operational_role_definitions(:marshal).description,
        active: "1",
        sort_order: operational_role_definitions(:marshal).sort_order
      }
    }

    assert_response :unprocessable_entity
    assert_includes response.body, "Edit roster role"
  end

  test "errors page shows persisted records" do
    sign_in_as members(:chair)

    get settings_system_errors_path

    assert_response :success
    assert_includes response.body, "SMTP timeout"
    assert_includes response.body, "communications.update_delivery"
  end

  test "jobs views only show jobs for the current organisation" do
    sign_in_as members(:chair)

    other_organization = Organization.create!(
      name: "South Coast Volunteers",
      slug: "south-coast-volunteers",
      timezone: "Pacific/Auckland",
      primary_contact_email: "admin@southcoastvolunteers.org.nz"
    )
    other_member = other_organization.members.create!(
      first_name: "Tui",
      last_name: "West",
      email: "chair@southcoastvolunteers.org.nz",
      status: "active",
      password: "password123",
      password_confirmation: "password123"
    )

    Settings::SendTestEmailJob.perform_later(
      organizations(:harbour).id,
      members(:chair).email,
      members(:chair).id
    )
    Settings::SendTestEmailJob.perform_later(
      other_organization.id,
      other_member.email,
      other_member.id
    )

    harbour_job = SolidQueue::Job.where("arguments::jsonb -> 'arguments' ->> 0 = ?", organizations(:harbour).id.to_s).first
    other_job = SolidQueue::Job.where("arguments::jsonb -> 'arguments' ->> 0 = ?", other_organization.id.to_s).first

    get settings_jobs_path

    assert_response :success
    assert_includes response.body, settings_job_path(harbour_job)
    refute_includes response.body, settings_job_path(other_job)

    get settings_root_path

    assert_response :success
    assert_includes response.body, settings_job_path(harbour_job)
    refute_includes response.body, settings_job_path(other_job)

    get settings_job_path(harbour_job)
    assert_response :success

    get settings_job_path(other_job)
    assert_response :not_found
  end

  test "jobs views include future organisation-scoped job classes automatically" do
    sign_in_as members(:chair)

    FutureOrganisationJob.perform_later(organizations(:harbour).id, "smoke")

    get settings_jobs_path

    assert_response :success
    assert_includes response.body, "FutureOrganisationJob"

    get settings_root_path

    assert_response :success
    assert_includes response.body, "FutureOrganisationJob"
  end

  test "settings admin filters ignore invalid dates" do
    sign_in_as members(:chair)

    get settings_jobs_path, params: { from: "not-a-date", to: "still-not-a-date" }
    assert_response :success

    get settings_system_errors_path, params: { from: "not-a-date", to: "still-not-a-date" }
    assert_response :success
  end

  test "email settings validate test recipient input and queue a real test email" do
    sign_in_as members(:chair)

    get settings_email_path
    assert_response :success
    assert_includes response.body, "Email delivery"

    post test_delivery_settings_email_path, params: { recipient_email: "not-an-email" }
    assert_redirected_to settings_email_path
    follow_redirect!
    assert_includes response.body, "Enter a valid recipient email for the test message."

    assert_difference -> { SolidQueue::Job.count } do
      post test_delivery_settings_email_path, params: { recipient_email: members(:chair).email }
    end

    assert_redirected_to settings_email_path
    assert_equal "queued", organizations(:harbour).reload.email_setting.last_test_status
  end

  test "jobs search works against stored job arguments without crashing" do
    sign_in_as members(:chair)

    Settings::SendTestEmailJob.perform_later(
      organizations(:harbour).id,
      members(:chair).email,
      members(:chair).id
    )

    get settings_jobs_path, params: { query: "SendTestEmailJob" }

    assert_response :success
    assert_includes response.body, "Settings::SendTestEmailJob"
  end

  test "xero only shows connected when a usable authenticated connection exists" do
    sign_in_as members(:chair)

    with_env("XERO_CLIENT_ID" => "client-id", "XERO_CLIENT_SECRET" => "client-secret") do
      organizations(:harbour).xero_connections.create!(
        tenant_id: "tenant-123",
        tenant_name: "Harbour Books",
        connected_at: Time.current
      )

      get settings_integrations_path

      assert_response :success
      assert_includes response.body, "Disconnected"

      connection = organizations(:harbour).xero_connections.latest.first
      connection.store_tokens!(access_token: "access", refresh_token: "refresh", expires_at: 2.hours.from_now)

      get settings_integrations_path

      assert_response :success
      assert_includes response.body, "Connected"
    end
  end

  test "xero stays disconnected when the stored token payload cannot be decrypted" do
    sign_in_as members(:chair)

    with_env("XERO_CLIENT_ID" => "client-id", "XERO_CLIENT_SECRET" => "client-secret") do
      organizations(:harbour).xero_connections.create!(
        tenant_id: "tenant-123",
        tenant_name: "Harbour Books",
        connected_at: Time.current,
        token_payload_ciphertext: "not-a-real-token"
      )

      get settings_integrations_path

      assert_response :success
      assert_includes response.body, "Disconnected"
      assert_equal "disconnected", organizations(:harbour).settings_resolver.provider_status("xero")
    end
  end

  test "xero client setup copy stays honest when only part of the env is configured" do
    sign_in_as members(:chair)

    with_env("XERO_CLIENT_ID" => "client-id", "XERO_CLIENT_SECRET" => nil) do
      get settings_integrations_path

      assert_response :success
    assert_includes response.body, "Client credentials are not configured."
    refute_includes response.body, "Client credentials are present."
    end
  end

  private
    def with_env(values)
      original = values.transform_values { |_,| nil }
      values.each_key { |key| original[key] = ENV[key] }
      values.each { |key, value| ENV[key] = value }
      yield
    ensure
      original&.each do |key, value|
        value.nil? ? ENV.delete(key) : ENV[key] = value
      end
    end

    def clear_queue_tables
      SolidQueue::BlockedExecution.delete_all
      SolidQueue::ClaimedExecution.delete_all
      SolidQueue::FailedExecution.delete_all
      SolidQueue::ReadyExecution.delete_all
      SolidQueue::RecurringExecution.delete_all
      SolidQueue::ScheduledExecution.delete_all
      SolidQueue::Job.delete_all
    end
end
