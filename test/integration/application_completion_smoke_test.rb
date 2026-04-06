require "test_helper"

class ApplicationCompletionSmokeTest < ActionDispatch::IntegrationTest
  test "chair can reach the completed product areas across all implemented phases" do
    sign_in_as members(:chair)

    document = create_smoke_document!
    constitution_document = create_smoke_constitution!

    [
      [ dashboard_path, "Overdue actions" ],
      [ members_path, nil ],
      [ member_path(members(:chair)), members(:chair).name ],
      [ meetings_path, nil ],
      [ meeting_path(meetings(:april_committee)), meetings(:april_committee).title ],
      [ decisions_path, nil ],
      [ decision_path(decisions(:agm_timeline)), decisions(:agm_timeline).title ],
      [ action_items_path, nil ],
      [ action_item_path(action_items(:agm_notice)), action_items(:agm_notice).title ],
      [ updates_path, nil ],
      [ operational_events_path, nil ],
      [ operational_event_path(operational_events(:sunday_running_day)), operational_events(:sunday_running_day).title ],
      [ settings_root_path, "Settings overview" ],
      [ settings_general_path, nil ],
      [ settings_membership_classes_path, nil ],
      [ settings_role_definitions_path, nil ],
      [ settings_groups_path, nil ],
      [ settings_operational_role_definitions_path, nil ],
      [ settings_communications_path, nil ],
      [ settings_email_path, nil ],
      [ settings_branding_path, nil ],
      [ settings_documents_path, nil ],
      [ settings_integrations_path, nil ],
      [ settings_ai_path, nil ],
      [ settings_compliance_path, nil ],
      [ settings_statutory_path, "Statutory records" ],
      [ settings_system_errors_path, "SMTP timeout" ],
      [ settings_jobs_path, nil ],
      [ compliance_findings_path, "Compliance matrix" ],
      [ disputes_path, nil ],
      [ dispute_path(disputes(:membership_concern)), disputes(:membership_concern).title ],
      [ interest_disclosures_path, nil ],
      [ interest_disclosure_path(interest_disclosures(:chair_supplier_interest)), interest_disclosures(:chair_supplier_interest).title ],
      [ regulatory_filings_path, nil ],
      [ regulatory_filing_path(regulatory_filings(:charities_return_2026)), "Charities return" ],
      [ officer_appointments_path, "Officer compliance" ],
      [ officer_appointment_path(officer_appointments(:chair_appointment)), officer_appointments(:chair_appointment).role_definition.name ],
      [ constitution_document_path(constitution_document), constitution_document.version_label ],
      [ documents_path, nil ],
      [ document_path(document), document.title ]
    ].each do |path, marker|
      get path
      assert_response :success, "expected #{path} to render successfully"
      assert_includes response.body, marker, "expected #{path} to include #{marker.inspect}" if marker.present?
      assert_includes response.body, "Sign out", "expected #{path} to render inside the main application shell"
      assert_includes response.body, "mobile-navigation-drawer", "expected #{path} to keep the mobile navigation drawer available"
      assert_includes response.body, "Open navigation", "expected #{path} to keep the mobile navigation trigger available"
    end
  end

  private
    def create_smoke_document!
      document = organizations(:harbour).documents.create!(
        title: "Smoke test governance pack",
        description: "Coverage document used to verify the completed document surface.",
        document_type: document_types(:committee_minutes),
        document_category: document_categories(:governance),
        visibility: "committee_only",
        uploaded_by: members(:chair)
      )

      document.add_version!(
        file: fixture_file_upload("sample.docx", "application/vnd.openxmlformats-officedocument.wordprocessingml.document"),
        uploaded_by: members(:chair),
        notes: "Initial smoke-test version"
      )

      document.document_links.create!(
        linkable: decisions(:agm_timeline),
        relationship_type: "reference"
      )

      document
    end

    def create_smoke_constitution!
      constitution_document = organizations(:harbour).constitution_documents.create!(
        version_label: "Smoke test constitution",
        effective_on: Date.new(2026, 1, 1),
        extraction_status: "pending",
        document: fixture_file_upload("constitution.txt", "text/plain")
      )
      constitution_document.extract_clauses!(requested_by: members(:chair))
      ComplianceFinding.refresh_for!(organizations(:harbour))
      constitution_document
    end
end
