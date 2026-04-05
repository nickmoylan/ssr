require "test_helper"

class GovernanceFlowTest < ActionDispatch::IntegrationTest
  test "chair can create and update meetings through the governance workflow" do
    sign_in_as members(:chair)

    assert_difference -> { Meeting.count } do
      post meetings_path, params: {
        meeting: {
          title: "May Committee Meeting",
          held_on: "2026-05-12",
          location: "Clubrooms",
          status: "scheduled",
          notes: "Monthly governance review."
        }
      }
    end

    meeting = Meeting.order(:id).last
    assert_redirected_to meeting_path(meeting)

    patch meeting_path(meeting), params: {
      meeting: {
        title: "May Committee Check-in",
        held_on: "2026-05-12",
        location: "Online",
        status: "scheduled",
        notes: "Updated location."
      }
    }

    assert_redirected_to meeting_path(meeting)
    assert_equal "May Committee Check-in", meeting.reload.title
    assert_equal "Online", meeting.location
  end

  test "invalid meeting submission renders the form again" do
    sign_in_as members(:chair)

    assert_no_difference -> { Meeting.count } do
      post meetings_path, params: {
        meeting: {
          title: "",
          held_on: "",
          location: "",
          status: "",
          notes: ""
        }
      }
    end

    assert_response :unprocessable_entity
    assert_includes response.body, "Meeting details"
  end

  test "chair records a decision and assigns approvers" do
    sign_in_as members(:chair)

    assert_difference -> { Decision.count } do
      post decisions_path, params: {
        decision: {
          title: "Approve winter roster approach",
          summary: "Use the updated roster plan and lock the volunteer briefing date.",
          meeting_id: meetings(:april_committee).id,
          proposed_on: Date.current.to_s,
          approver_ids: [ members(:secretary).id.to_s ]
        }
      }
    end

    decision = Decision.order(:id).last
    assert_redirected_to decision_path(decision)
    assert_equal "pending_approval", decision.status
    assert_equal [ members(:secretary).id ], decision.approver_ids
  end

  test "approver can approve a decision" do
    sign_in_as members(:secretary)

    patch approve_decision_approval_path(decision_approvals(:secretary_pending))

    assert_redirected_to decision_path(decisions(:agm_timeline))
    assert_equal "approved", decisions(:agm_timeline).reload.status
  end

  test "non approver cannot reject a decision approval" do
    sign_in_as members(:volunteer)

    patch reject_decision_approval_path(decision_approvals(:secretary_pending))

    assert_redirected_to decision_path(decisions(:agm_timeline))
    assert_equal "pending", decision_approvals(:secretary_pending).reload.status
  end

  test "chair can create and update an action item" do
    sign_in_as members(:chair)

    assert_difference -> { ActionItem.count } do
      post action_items_path, params: {
        action_item: {
          meeting_id: meetings(:april_committee).id,
          decision_id: decisions(:agm_timeline).id,
          owner_id: members(:chair).id,
          title: "Book volunteer briefing room",
          details: "Lock in the room before the briefing notice goes out.",
          status: "open",
          due_on: (Date.current + 10.days).to_s
        }
      }
    end

    action_item = ActionItem.order(:id).last
    assert_redirected_to action_item_path(action_item)

    patch action_item_path(action_item), params: {
      action_item: {
        meeting_id: meetings(:april_committee).id,
        decision_id: decisions(:agm_timeline).id,
        owner_id: members(:secretary).id,
        title: "Book volunteer briefing room",
        details: "Now owned by the secretary.",
        status: "in_progress",
        due_on: (Date.current + 12.days).to_s
      }
    }

    assert_redirected_to action_item_path(action_item)
    assert_equal "in_progress", action_item.reload.status
    assert_equal members(:secretary), action_item.owner
  end

  test "invalid action item update renders the edit form" do
    sign_in_as members(:chair)

    patch action_item_path(action_items(:agm_notice)), params: {
      action_item: {
        meeting_id: meetings(:april_committee).id,
        decision_id: decisions(:agm_timeline).id,
        owner_id: members(:chair).id,
        title: "",
        details: action_items(:agm_notice).details,
        status: action_items(:agm_notice).status,
        due_on: action_items(:agm_notice).due_on.to_s
      }
    }

    assert_response :unprocessable_entity
    assert_includes response.body, "Edit action item"
  end

  test "decision create rolls back when approver assignment is invalid" do
    sign_in_as members(:chair)

    assert_no_difference -> { Decision.count } do
      post decisions_path, params: {
        decision: {
          title: "Broken decision",
          summary: "This should not persist.",
          proposed_on: Date.current.to_s,
          approver_ids: [ "999999" ]
        }
      }
    end

    assert_response :unprocessable_entity
  end

  test "decision update rolls back when approver assignment is invalid" do
    sign_in_as members(:chair)

    patch decision_path(decisions(:agm_timeline)), params: {
      decision: {
        title: "Changed title",
        summary: decisions(:agm_timeline).summary,
        meeting_id: decisions(:agm_timeline).meeting_id,
        proposed_on: decisions(:agm_timeline).proposed_on.to_s,
        approver_ids: [ "999999" ]
      }
    }

    assert_response :unprocessable_entity
    assert_equal "Confirm AGM preparation timeline", decisions(:agm_timeline).reload.title
  end

  test "chair can run a structured meeting with agenda minutes quorum and agm checklist" do
    sign_in_as members(:chair)

    patch meeting_path(meetings(:april_committee)), params: {
      meeting: {
        title: meetings(:april_committee).title,
        held_on: meetings(:april_committee).held_on.to_s,
        location: meetings(:april_committee).location,
        status: meetings(:april_committee).status,
        notes: meetings(:april_committee).notes,
        meeting_kind: "agm",
        group_id: groups(:governance).id,
        quorum_override: 2
      }
    }

    assert_redirected_to meeting_path(meetings(:april_committee))

    create_linked_document!(
      meeting: meetings(:april_committee),
      title: "Annual report 2026",
      document_type: document_types(:annual_report)
    )
    create_linked_document!(
      meeting: meetings(:april_committee),
      title: "Financial statements 2026",
      document_type: document_types(:financial_report)
    )

    assert_difference -> { AgendaItem.count } do
      post meeting_agenda_items_path(meetings(:april_committee)), params: {
        agenda_item: {
          title: "Approve annual report",
          description: "Confirm the annual report is ready for the AGM.",
          position: 2,
          linked_reference: "Decision:#{decisions(:agm_timeline).id}"
        }
      }
    end

    assert_difference -> { MinuteEntry.count } do
      post meeting_minute_entries_path(meetings(:april_committee)), params: {
        minute_entry: {
          position: 1,
          section_type: "discussion",
          content: "Members reviewed the AGM preparation status and agreed the papers were nearly ready.",
          decision_id: decisions(:agm_timeline).id,
          action_item_id: action_items(:agm_notice).id
        }
      }
    end

    assert_difference -> { MeetingAttendance.count } do
      post meeting_meeting_attendances_path(meetings(:april_committee)), params: {
        meeting_attendance: {
          member_id: members(:volunteer).id,
          present: "1"
        }
      }
    end

    patch meeting_agm_checklist_path(meetings(:april_committee)), params: {
      agm_checklist: {
        conflicts_summary_generated: "1"
      }
    }

    get meeting_path(meetings(:april_committee))
    assert_response :success
    assert_includes response.body, "Agenda"
    assert_includes response.body, "Quorum met"
    assert_includes response.body, "Approve annual report"
    assert_includes response.body, "AGM checklist"
  end

  test "agm checklist still flags missing documents even if the record booleans say ready" do
    sign_in_as members(:chair)

    meetings(:april_committee).update!(meeting_kind: "agm")
    agm_checklists(:april_agm).update!(
      annual_report_attached: true,
      financial_statements_attached: true,
      conflicts_summary_generated: true
    )

    get meeting_path(meetings(:april_committee))

    assert_response :success
    assert_includes response.body, "Attach the annual report"
    assert_includes response.body, "Attach the financial statements"
    assert_includes response.body, "Missing"
  end

  test "the same proxy cannot be recorded twice for one meeting" do
    sign_in_as members(:chair)

    proxy_holder = organizations(:harbour).members.create!(
      first_name: "Mika",
      last_name: "Tane",
      email: "mika.tane@example.org",
      phone: "021 555 0190",
      status: "active",
      password: "password123",
      password_confirmation: "password123"
    )
    absent_member = organizations(:harbour).members.create!(
      first_name: "Nia",
      last_name: "Peters",
      email: "nia.peters@example.org",
      phone: "021 555 0191",
      status: "active",
      password: "password123",
      password_confirmation: "password123"
    )

    assert_difference -> { MeetingAttendance.count } do
      post meeting_meeting_attendances_path(meetings(:april_committee)), params: {
        meeting_attendance: {
          member_id: proxy_holder.id,
          proxy_for_member_id: absent_member.id,
          present: "1"
        }
      }
    end

    assert_no_difference -> { MeetingAttendance.count } do
      post meeting_meeting_attendances_path(meetings(:april_committee)), params: {
        meeting_attendance: {
          member_id: members(:volunteer).id,
          proxy_for_member_id: absent_member.id,
          present: "1"
        }
      }
    end

    assert_redirected_to meeting_path(meetings(:april_committee))
    follow_redirect!
    assert_includes response.body, "Proxy for member has already been recorded for this meeting"
  end

  test "a proxy cannot be recorded for someone already marked present" do
    sign_in_as members(:chair)

    proxy_holder = organizations(:harbour).members.create!(
      first_name: "Mia",
      last_name: "Kerr",
      email: "mia.kerr@example.org",
      phone: "021 555 0192",
      status: "active",
      password: "password123",
      password_confirmation: "password123"
    )

    assert_no_difference -> { MeetingAttendance.count } do
      post meeting_meeting_attendances_path(meetings(:april_committee)), params: {
        meeting_attendance: {
          member_id: proxy_holder.id,
          proxy_for_member_id: members(:chair).id,
          present: "1"
        }
      }
    end

    assert_redirected_to meeting_path(meetings(:april_committee))
    follow_redirect!
    assert_includes response.body, "Proxy for member is already recorded as present for this meeting"
  end

  test "governance registers can be filtered by group and date" do
    sign_in_as members(:chair)

    meeting = organizations(:harbour).meetings.create!(
      title: "Fundraising planning",
      held_on: Date.new(2026, 5, 2),
      location: "Online",
      status: "scheduled",
      meeting_kind: "subcommittee",
      group: groups(:fundraising_subcommittee)
    )
    decision = organizations(:harbour).decisions.create!(
      meeting: meeting,
      group: groups(:fundraising_subcommittee),
      creator: members(:chair),
      title: "Recommend donor campaign",
      summary: "Prepare a donor campaign recommendation for the committee.",
      proposed_on: Date.new(2026, 5, 2),
      requires_general_meeting: true
    )
    organizations(:harbour).action_items.create!(
      meeting: meeting,
      decision: decision,
      group: groups(:fundraising_subcommittee),
      owner: members(:chair),
      title: "Draft donor campaign brief",
      details: "Prepare a committee-ready brief.",
      status: "open",
      due_on: Date.new(2026, 5, 9)
    )

    get meetings_path, params: { group_id: groups(:fundraising_subcommittee).id }
    assert_response :success
    assert_includes response.body, "Fundraising planning"
    assert_not_includes response.body, "April Committee Meeting"

    get decisions_path, params: { group_id: groups(:fundraising_subcommittee).id }
    assert_response :success
    assert_includes response.body, "Recommend donor campaign"
    assert_not_includes response.body, "Confirm AGM preparation timeline"

    get action_items_path, params: { group_id: groups(:fundraising_subcommittee).id }
    assert_response :success
    assert_includes response.body, "Draft donor campaign brief"
    assert_not_includes response.body, "Draft AGM notice"
  end

  test "member can submit an information request and chair can respond" do
    sign_in_as members(:volunteer)

    assert_difference -> { InformationRequest.count } do
      post information_requests_path, params: {
        information_request: {
          request_text: "Please share the final AGM papers once they are ready."
        }
      }
    end

    information_request = InformationRequest.order(:id).last
    assert_redirected_to information_request_path(information_request)

    sign_in_as members(:chair)

    patch information_request_path(information_request), params: {
      information_request: {
        status: "responded",
        response: "The final AGM papers are now linked to the meeting record."
      }
    }

    assert_redirected_to information_request_path(information_request)
    assert_equal "responded", information_request.reload.status
    assert_equal "The final AGM papers are now linked to the meeting record.", information_request.response
  end

  test "reopening an information request clears the responded timestamp" do
    sign_in_as members(:chair)

    information_request = information_requests(:minutes_request)
    information_request.update!(
      status: "responded",
      response: "Already sent.",
      responded_at: 2.days.ago
    )

    patch information_request_path(information_request), params: {
      information_request: {
        status: "submitted",
        response: "Still gathering the final papers."
      }
    }

    assert_redirected_to information_request_path(information_request)
    assert_equal "submitted", information_request.reload.status
    assert_nil information_request.responded_at
  end

  test "unfinancial members are surfaced in the governance experience" do
    sign_in_as members(:chair)

    members(:volunteer).update!(financial_status: "unfinancial")

    get member_path(members(:volunteer))
    assert_response :success
    assert_includes response.body, "Unfinancial"
    assert_includes response.body, "Cannot vote"

    get dashboard_path
    assert_response :success
    assert_includes response.body, "Membership standing"
    assert_includes response.body, "#{members(:volunteer).name} is flagged unfinancial"
  end

  test "subcommittee meetings do not satisfy the main committee meeting cadence warning" do
    sign_in_as members(:chair)

    organizations(:harbour).compliance_setting.update!(
      committee_meeting_frequency_days: 14,
      warning_threshold_days: 7
    )
    meetings(:april_committee).update!(held_on: Date.current - 40.days, status: "held", meeting_kind: "committee")
    organizations(:harbour).meetings.create!(
      title: "Fundraising subcommittee catch-up",
      held_on: Date.current - 2.days,
      location: "Online",
      status: "held",
      meeting_kind: "subcommittee",
      group: groups(:fundraising_subcommittee)
    )

    get dashboard_path

    assert_response :success
    assert_includes response.body, "Schedule the next committee meeting"
    assert_includes response.body, "No committee meeting has been recorded inside the 14-day window."
  end

  private
    def create_linked_document!(meeting:, title:, document_type:)
      document = organizations(:harbour).documents.create!(
        title:,
        description: "Governance acceptance coverage attachment.",
        document_type:,
        document_category: document_categories(:governance),
        visibility: "committee_only",
        uploaded_by: members(:chair)
      )

      document.add_version!(
        file: fixture_file_upload("sample.docx", "application/vnd.openxmlformats-officedocument.wordprocessingml.document"),
        uploaded_by: members(:chair),
        notes: "Acceptance coverage document"
      )

      document.document_links.create!(
        linkable: meeting,
        relationship_type: "briefing"
      )

      document
    end
end
