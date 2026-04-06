require "test_helper"

class AiAssistFlowTest < ActionDispatch::IntegrationTest
  def with_stubbed_constructor(klass, replacement)
    singleton = class << klass; self; end
    singleton.alias_method :__codex_original_new, :new
    singleton.define_method(:new) { |*| replacement }
    yield
  ensure
    singleton.alias_method :new, :__codex_original_new
    singleton.remove_method :__codex_original_new
  end

  test "chair can review ai generated decisions before creating draft decisions" do
    sign_in_as members(:chair)
    enable_ai!(analysis: true)

    extractor = Object.new
    def extractor.call(meeting:, notes_text:)
      {
        "decisions" => [
          {
            "title" => "Approve winter operating plan",
            "summary" => "Adopt the updated winter operating plan and briefing timeline."
          }
        ]
      }
    end

    with_stubbed_constructor(Ai::DecisionExtractor, extractor) do
      assert_difference -> { AiRun.count } do
        post ai_runs_path, params: {
          assistant_name: "decision_extractor",
          context_type: "Meeting",
          context_id: meetings(:april_committee).id,
          notes_text: "Decision: approve the updated winter operating plan."
        }
      end
    end

    ai_run = AiRun.order(:id).last
    get ai_run_path(ai_run)
    assert_response :success
    assert_includes response.body, "Draft decisions"

    assert_difference -> { Decision.count } do
      patch ai_run_path(ai_run), params: {
        ai_run: {
          decisions: {
            "0" => {
              title: "Approve winter operating plan",
              summary: "Adopt the updated winter operating plan and briefing timeline."
            }
          }
        }
      }
    end

    assert_redirected_to meeting_path(meetings(:april_committee))
    assert ai_run.reload.accepted?
  end

  test "chair can review ai drafted update before creating the draft record" do
    sign_in_as members(:chair)
    enable_ai!(drafting: true)

    writer = Object.new
    def writer.call(prompt:, template_name:, audience_label:, publication_label:)
      {
        "title" => "Committee update for April",
        "subject" => "April committee update",
        "body" => "Here is the latest committee update covering the AGM timeline and roster gaps.",
        "audience_kind" => "committee",
        "group_id" => nil
      }
    end

    with_stubbed_constructor(Ai::UpdateWriter, writer) do
      post ai_runs_path, params: {
        assistant_name: "update_writer",
        context_type: "Organization",
        context_id: organizations(:harbour).id,
        prompt: "Draft a committee update covering the AGM timeline and roster gaps.",
        template_name: "Committee update",
        audience_label: "Committee members",
        audience_kind: "committee"
      }
    end

    ai_run = AiRun.order(:id).last

    assert_difference -> { Update.count } do
      patch ai_run_path(ai_run), params: {
        ai_run: {
          update: {
            title: "Committee update for April",
            subject: "April committee update",
            body: "Here is the latest committee update covering the AGM timeline and roster gaps.",
            audience_kind: "committee",
            group_id: ""
          }
        }
      }
    end

    update = Update.order(:id).last
    assert_redirected_to edit_update_path(update)
    assert_equal "committee", update.reload.audience.kind
    assert ai_run.reload.accepted?
  end

  test "communications editor can use ai to draft an update" do
    communicator = create_management_member!(
      email: "comms.editor@example.org",
      role: "communications_editor",
      first_name: "Piper",
      last_name: "Reed"
    )
    sign_in_as communicator
    enable_ai!(drafting: true)

    writer = Object.new
    def writer.call(prompt:, template_name:, audience_label:, publication_label:)
      {
        "title" => "Weekend update",
        "subject" => "Weekend update",
        "body" => "Volunteer briefing is locked in for Saturday morning.",
        "audience_kind" => "all_members",
        "group_id" => nil
      }
    end

    with_stubbed_constructor(Ai::UpdateWriter, writer) do
      assert_difference -> { AiRun.count } do
        post ai_runs_path, params: {
          assistant_name: "update_writer",
          context_type: "Organization",
          context_id: organizations(:harbour).id,
          prompt: "Draft a short member update for the weekend briefing.",
          template_name: "Weekend update",
          audience_label: "Members"
        }
      end
    end

    assert_redirected_to ai_run_path(AiRun.order(:id).last)
  end

  test "chair can review ai suggested constitution mappings before saving them" do
    sign_in_as members(:chair)
    enable_ai!(analysis: true)

    constitution_document = organizations(:harbour).constitution_documents.create!(
      version_label: "Working Constitution",
      effective_on: Date.new(2026, 1, 1),
      document: fixture_file_upload("constitution.txt", "text/plain")
    )
    constitution_document.extract_clauses!

    mapper = Object.new
    def mapper.call(constitution_document:)
      {
        "mappings" => [
          {
            "requirement_id" => ComplianceRequirement.find_by!(code: "constitution_purpose_clause").id,
            "clause_number" => "1",
            "status" => "aligned",
            "rationale" => "Clause 1 states the organisation's purpose clearly."
          }
        ]
      }
    end

    with_stubbed_constructor(Ai::ConstitutionMapper, mapper) do
      post ai_runs_path, params: {
        assistant_name: "constitution_mapper",
        context_type: "ConstitutionDocument",
        context_id: constitution_document.id
      }
    end

    ai_run = AiRun.order(:id).last

    assert_difference -> { ClauseMapping.count } do
      patch ai_run_path(ai_run), params: {
        ai_run: {
          mappings: {
            "0" => {
              requirement_id: ComplianceRequirement.find_by!(code: "constitution_purpose_clause").id,
              clause_number: "1",
              status: "aligned",
              rationale: "Clause 1 states the organisation's purpose clearly."
            }
          }
        }
      }
    end

    assert_redirected_to constitution_document_path(constitution_document)
    assert ai_run.reload.accepted?
  end

  test "chair can review ai document summary before saving it to the document record" do
    sign_in_as members(:chair)
    enable_ai!(summaries: true)

    post documents_path, params: {
      document: {
        title: "Roster briefing notes",
        description: "Working note set for the next running day.",
        document_type_id: document_types(:general).id,
        document_category_id: document_categories(:operations).id,
        visibility: "members"
      },
      document_version: {
        file: fixture_file_upload("constitution.txt", "text/plain"),
        notes: "Plain-text source"
      }
    }

    document = Document.order(:id).last

    summarizer = Object.new
    def summarizer.call(document:)
      {
        "summary" => "This document sets out the main roster briefing points for the next running day.",
        "key_points" => [
          "Confirm role coverage before Friday.",
          "Share the final brief with volunteers once assignments are accepted.",
          "Follow up any remaining gaps the day before the event."
        ],
        "document_type_id" => DocumentType.find_by!(code: "policy").id.to_s
      }
    end

    with_stubbed_constructor(Ai::DocumentSummarizer, summarizer) do
      assert_difference -> { AiRun.count } do
        post ai_runs_path, params: {
          assistant_name: "document_summarizer",
          context_type: "Document",
          context_id: document.id
        }
      end
    end

    ai_run = AiRun.order(:id).last

    get ai_run_path(ai_run)
    assert_response :success
    assert_includes response.body, "Document summary review"

    patch ai_run_path(ai_run), params: {
      ai_run: {
        summary: "This document sets out the main roster briefing points for the next running day.",
        document_type_id: document_types(:policy).id.to_s,
        key_points: {
          "0" => { text: "Confirm role coverage before Friday." },
          "1" => { text: "Share the final brief with volunteers once assignments are accepted." },
          "2" => { text: "Follow up any remaining gaps the day before the event." }
        }
      }
    }

    assert_redirected_to document_path(document)
    assert ai_run.reload.accepted?
    assert_equal "This document sets out the main roster briefing points for the next running day.", document.reload.summary
    assert_equal "Policy", document.document_type.name
    assert_equal 3, document.key_points_json.size
  end

  test "operations manager can run ai document summaries" do
    manager = create_management_member!(
      email: "ops.ai@example.org",
      role: "operations_manager",
      first_name: "Jules",
      last_name: "North"
    )
    sign_in_as manager
    enable_ai!(summaries: true)

    post documents_path, params: {
      document: {
        title: "Boat ramp checklist",
        description: "Operations checklist for ramp setup.",
        document_type_id: document_types(:general).id,
        document_category_id: document_categories(:operations).id,
        visibility: "members"
      },
      document_version: {
        file: fixture_file_upload("constitution.txt", "text/plain"),
        notes: "Checklist source"
      }
    }

    document = Document.order(:id).last

    summarizer = Object.new
    def summarizer.call(document:)
      {
        "summary" => "This checklist covers setup and safety checks before the running day opens.",
        "key_points" => [ "Check signage.", "Confirm volunteer coverage." ],
        "document_type_id" => DocumentType.find_by!(code: "general").id.to_s
      }
    end

    with_stubbed_constructor(Ai::DocumentSummarizer, summarizer) do
      assert_difference -> { AiRun.count } do
        post ai_runs_path, params: {
          assistant_name: "document_summarizer",
          context_type: "Document",
          context_id: document.id
        }
      end
    end

    assert_redirected_to ai_run_path(AiRun.order(:id).last)
  end

  test "ai run is blocked with a clear message when the required capability is turned off" do
    sign_in_as members(:chair)

    post documents_path, params: {
      document: {
        title: "Blocked AI summary",
        description: "Document used to verify AI readiness messaging.",
        document_type_id: document_types(:general).id,
        document_category_id: document_categories(:operations).id,
        visibility: "members"
      },
      document_version: {
        file: fixture_file_upload("constitution.txt", "text/plain"),
        notes: "Plain-text source"
      }
    }

    document = Document.order(:id).last

    assert_no_difference -> { AiRun.count } do
      post ai_runs_path, params: {
        assistant_name: "document_summarizer",
        context_type: "Document",
        context_id: document.id
      }
    end

    assert_redirected_to dashboard_path
    follow_redirect!
    assert_includes response.body, "Turn on AI in Settings before using this AI assist feature."
  end

  test "missing ai context returns not found and does not create a system error" do
    sign_in_as members(:chair)
    enable_ai!(analysis: true)

    assert_no_difference -> { SystemError.count } do
      post ai_runs_path, params: {
        assistant_name: "decision_extractor",
        context_type: "Meeting",
        context_id: "-1",
        notes_text: "Decision: approve the updated winter operating plan."
      }
    end

    assert_response :not_found
  end

  test "chair can review ai governance gap suggestions before creating follow-up work" do
    sign_in_as members(:chair)
    enable_ai!(analysis: true)

    analyzer = Object.new
    def analyzer.call(organization:)
      {
        "suggestions" => [
          {
            "kind" => "create_meeting",
            "title" => "Schedule the next committee meeting",
            "details" => "Record the next committee meeting before the frequency threshold is breached.",
            "due_in_days" => 7,
            "meeting_kind" => "committee"
          },
          {
            "kind" => "attach_document",
            "title" => "Attach the AGM financial statements",
            "details" => "Link the final financial statements to the AGM meeting pack.",
            "due_in_days" => 3,
            "meeting_kind" => "agm"
          }
        ]
      }
    end

    with_stubbed_constructor(Ai::GovernanceGapAnalyzer, analyzer) do
      assert_difference -> { AiRun.count } do
        post ai_runs_path, params: {
          assistant_name: "governance_gap_analyzer",
          context_type: "Organization",
          context_id: organizations(:harbour).id
        }
      end
    end

    ai_run = AiRun.order(:id).last

    assert_difference -> { Meeting.count }, 1 do
      assert_difference -> { ActionItem.count }, 1 do
        patch ai_run_path(ai_run), params: {
          ai_run: {
            suggestions: {
              "0" => {
                kind: "create_meeting",
                title: "Schedule the next committee meeting",
                details: "Record the next committee meeting before the frequency threshold is breached.",
                due_on: (Date.current + 7.days).to_s,
                meeting_kind: "committee",
                owner_id: ""
              },
              "1" => {
                kind: "attach_document",
                title: "Attach the AGM financial statements",
                details: "Link the final financial statements to the AGM meeting pack.",
                due_on: (Date.current + 3.days).to_s,
                meeting_kind: "agm",
                owner_id: members(:chair).id.to_s
              }
            }
          }
        }
      end
    end

    assert_redirected_to dashboard_path
    assert ai_run.reload.accepted?
  end

  private
    def enable_ai!(drafting: false, summaries: false, analysis: false)
      organizations(:harbour).ai_setting.update!(
        provider_name: "openai",
        provider_model: "gpt-4o-mini",
        provider_api_key: "sk-test-123",
        enabled: true,
        drafting_enabled: drafting,
        summaries_enabled: summaries,
        analysis_enabled: analysis
      )
    end

    def create_management_member!(email:, role:, first_name:, last_name:)
      organization = organizations(:harbour)
      user = User.create!(
        email: email,
        name: "#{first_name} #{last_name}",
        password: "password123",
        password_confirmation: "password123",
        active: true
      )
      member = organization.members.create!(
        user: user,
        first_name: first_name,
        last_name: last_name,
        email: email,
        status: "active",
        financial_status: "financial",
        notes: "#{role.humanize} fixture for AI permissions."
      )
      user.organization_memberships.create!(
        organization: organization,
        member: member,
        role: role,
        active: true,
        invited_at: Time.current,
        accepted_at: Time.current
      )

      member
    end
end
