require "test_helper"

class StatutoryComplianceFlowTest < ActionDispatch::IntegrationTest
  test "chair can manage a dispute end to end and queue reminders" do
    sign_in_as members(:chair)

    assert_difference -> { Dispute.count } do
      post disputes_path, params: {
        dispute: {
          title: "Roster conduct complaint",
          summary: "Complaint about conduct during a volunteer briefing.",
          status: "open",
          opened_at: "2026-04-06 10:00"
        }
      }
    end

    dispute = Dispute.order(:id).last
    assert_redirected_to dispute_path(dispute)

    assert_difference -> { dispute.dispute_parties.count } do
      post dispute_dispute_parties_path(dispute), params: {
        dispute_party: {
          role_in_dispute: "complainant",
          party_type: "Member",
          party_id: members(:volunteer).id,
          email: members(:volunteer).email
        }
      }
    end

    assert_difference -> { dispute.dispute_steps.count } do
      post dispute_dispute_steps_path(dispute), params: {
        dispute_step: {
          step_type: "notice_sent",
          title: "Notice sent",
          description: "Sent written notice and invited a response.",
          due_on: (Date.current + 5.days).to_s,
          status: "pending"
        }
      }
    end

    step = dispute.reload.dispute_steps.order(:id).last
    assert_difference -> { SolidQueue::Job.count }, 1 do
      post send_step_reminder_dispute_path(dispute)
    end

    assert_redirected_to dispute_path(dispute)

    patch dispute_dispute_step_path(dispute, step), params: {
      dispute_step: {
        due_on: (Date.current + 2.days).to_s,
        status: "completed"
      }
    }

    assert_redirected_to dispute_path(dispute)
    assert_equal "completed", step.reload.status

    post dispute_dispute_decision_path(dispute), params: {
      dispute_decision: {
        outcome: "settled",
        decided_at: "2026-04-10 17:30",
        rationale: "Recorded the response and closed the matter with a process reminder.",
        notes: "Decision approved by the chair."
      }
    }

    assert_redirected_to dispute_path(dispute)
    assert_equal "resolved", dispute.reload.status
    assert_equal "settled", dispute.dispute_decision.outcome
  end

  test "chair can record an interest disclosure from a decision and update the register" do
    sign_in_as members(:chair)

    assert_difference -> { InterestDisclosure.count } do
      post interest_disclosures_path, params: {
        interest_disclosure: {
          member_id: members(:chair).id,
          title: "Printer supplier connection",
          description: "Family member works for the printer.",
          interest_type: "family",
          disclosed_on: Date.current.to_s,
          active: "1",
          notes: "Must not vote on this supplier decision.",
          related_type: "Decision",
          related_id: decisions(:agm_timeline).id,
          action_taken: "Declared before the procurement discussion.",
          recusal_required: "1",
          recusal_recorded: "0"
        }
      }
    end

    disclosure = InterestDisclosure.order(:id).last
    assert_redirected_to interest_disclosure_path(disclosure)
    assert_equal decisions(:agm_timeline), disclosure.interest_register_entries.last.related

    entry = disclosure.interest_register_entries.last
    patch interest_disclosure_interest_register_entry_path(disclosure, entry), params: {
      interest_register_entry: {
        action_taken: "Declared, left the room, and the recusal was minuted.",
        recusal_required: "1",
        recusal_recorded: "1"
      }
    }

    assert_redirected_to interest_disclosure_path(disclosure)
    assert entry.reload.recusal_recorded?

    get decision_path(decisions(:agm_timeline))
    assert_response :success
    assert_includes response.body, "Interests register"
    assert_includes response.body, "Printer supplier connection"
  end

  test "interest disclosure create rolls back when the linked matter is stale" do
    sign_in_as members(:chair)

    assert_no_difference -> { InterestDisclosure.count } do
      post interest_disclosures_path, params: {
        interest_disclosure: {
          member_id: members(:chair).id,
          title: "Broken linked disclosure",
          description: "Should not persist if the related matter is missing.",
          interest_type: "family",
          disclosed_on: Date.current.to_s,
          active: "1",
          related_type: "Decision",
          related_id: "999999",
          action_taken: "Declared before discussion."
        }
      }
    end

    assert_response :unprocessable_entity
    assert_includes response.body, "related matter could not be found"
  end

  test "chair can maintain statutory office and contact history through settings" do
    sign_in_as members(:chair)

    assert_difference -> { RegisteredOfficeRecord.count } do
      post settings_registered_office_records_path, params: {
        registered_office_record: {
          address: "34 Marina Parade\nAuckland 1010",
          effective_on: "2026-05-01"
        }
      }
    end

    assert_redirected_to settings_statutory_path
    assert_equal "34 Marina Parade\nAuckland 1010", organizations(:harbour).reload.current_registered_office_record.address
    assert_equal Date.new(2026, 4, 30), registered_office_records(:current_office).reload.ended_on

    assert_difference -> { ContactPersonRecord.count } do
      post settings_contact_person_records_path, params: {
        contact_person_record: {
          member_id: members(:chair).id,
          full_name: "",
          email: "",
          phone: "",
          address: "34 Marina Parade\nAuckland 1010",
          effective_on: "2026-05-01"
        }
      }
    end

    assert_redirected_to settings_statutory_path
    assert_equal members(:chair).email, organizations(:harbour).reload.current_contact_person_records.first.email
  end

  test "registered office edits cannot create overlapping current history" do
    sign_in_as members(:chair)

    patch settings_registered_office_record_path(registered_office_records(:old_office)), params: {
      registered_office_record: {
        address: registered_office_records(:old_office).address,
        effective_on: "2025-12-15",
        ended_on: ""
      }
    }

    assert_response :unprocessable_entity
    assert_includes response.body, "overlaps with another recorded office period"
  end

  test "contact person edits cannot create overlapping current history" do
    sign_in_as members(:chair)

    patch settings_contact_person_record_path(contact_person_records(:former_contact)), params: {
      contact_person_record: {
        member_id: "",
        full_name: contact_person_records(:former_contact).full_name,
        email: contact_person_records(:former_contact).email,
        phone: contact_person_records(:former_contact).phone,
        address: contact_person_records(:former_contact).address,
        effective_on: "2025-12-15",
        ended_on: ""
      }
    }

    assert_response :unprocessable_entity
    assert_includes response.body, "overlaps with another recorded contact period"
  end

  test "chair can manage filings, attach supporting records, and queue reminders" do
    sign_in_as members(:chair)

    assert_difference -> { RegulatoryFiling.count } do
      post regulatory_filings_path, params: {
        regulatory_filing: {
          filing_type: "other",
          period_start: "2026-01-01",
          period_end: "2026-12-31",
          due_on: (Date.current + 12.days).to_s,
          status: "due",
          reference_number: "MISC-2026-01",
          notes: "Example regulator filing."
        }
      }
    end

    filing = RegulatoryFiling.order(:id).last
    assert_redirected_to regulatory_filing_path(filing)

    patch regulatory_filing_financial_statement_record_path(filing), params: {
      financial_statement_record: {
        status: "in_progress",
        prepared_on: Date.current.to_s,
        reviewed_on: "",
        notes: "Drafting financial statements now."
      }
    }

    assert_redirected_to regulatory_filing_path(filing)
    assert_equal "in_progress", filing.reload.financial_statement_record.status

    patch regulatory_filing_annual_return_record_path(filing), params: {
      annual_return_record: {
        status: "submitted",
        due_on: filing.due_on.to_s,
        submitted_on: Date.current.to_s,
        notes: "Return lodged with the regulator."
      }
    }

    assert_redirected_to regulatory_filing_path(filing)
    assert_equal "submitted", filing.reload.annual_return_record.status

    document_type = document_types(:general)
    document_category = document_categories(:general)

    assert_difference -> { Document.count } do
      post documents_path, params: {
        document: {
          title: "Lodgement pack",
          description: "Supporting filing pack.",
          document_type_id: document_type.id,
          document_category_id: document_category.id,
          visibility: "committee_only"
        },
        document_version: {
          file: fixture_file_upload("sample.pdf", "application/pdf"),
          notes: "Initial filing pack"
        },
        linkable_type: "RegulatoryFiling",
        linkable_id: filing.id,
        relationship_type: "evidence"
      }
    end

    assert_equal filing, Document.order(:id).last.document_links.last.linkable

    assert_difference -> { SolidQueue::Job.count }, 1 do
      post send_reminder_regulatory_filing_path(filing)
    end

    assert_redirected_to regulatory_filing_path(filing)
  end

  test "officer compliance list supports statutory filters and updates records" do
    sign_in_as members(:chair)

    get officer_appointments_path, params: { filter: "missing_consent" }
    assert_response :success
    assert_includes response.body, officer_appointments(:chair_appointment).role_definition.name
    refute_includes response.body, officer_appointments(:secretary_appointment).member.name

    patch officer_appointment_path(officer_appointments(:chair_appointment)), params: {
      officer_appointment: {
        consent_on: Date.current.to_s,
        qualification_certified_on: Date.current.to_s,
        status: "active",
        qualification_status: "eligible",
        disqualification_checked_on: Date.current.to_s,
        eligibility_notes: "Reviewed and confirmed.",
        notes: "All statutory checks complete."
      }
    }

    assert_redirected_to officer_appointment_path(officer_appointments(:chair_appointment))
    assert officer_appointments(:chair_appointment).reload.compliance_complete?
  end
end
