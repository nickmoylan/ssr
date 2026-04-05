require "test_helper"

class DocumentManagementTest < ActionDispatch::IntegrationTest
  setup do
    clear_queue_tables
  end

  test "chair can upload a document linked to a meeting and add a new version" do
    sign_in_as members(:chair)

    assert_difference -> { Document.count } => 1, -> { DocumentVersion.count } => 1, -> { DocumentLink.count } => 1 do
      post documents_path, params: {
        document: {
          title: "April meeting pack",
          description: "Agenda, notes, and briefing material.",
          document_type_id: document_types(:committee_minutes).id,
          document_category_id: document_categories(:governance).id,
          visibility: "committee_only"
        },
        document_version: {
          file: fixture_file_upload("sample.docx", "application/vnd.openxmlformats-officedocument.wordprocessingml.document"),
          notes: "Initial committee pack"
        },
        linkable_type: "Meeting",
        linkable_id: meetings(:april_committee).id,
        relationship_type: "minutes"
      }
    end

    document = Document.order(:id).last

    assert_redirected_to meeting_path(meetings(:april_committee))

    follow_redirect!
    assert_response :success
    assert_includes response.body, "April meeting pack"

    get documents_path
    assert_response :success
    assert_includes response.body, "April meeting pack"

    assert_difference -> { document.reload.document_versions.count } do
      post document_document_versions_path(document), params: {
        document_version: {
          file: fixture_file_upload("constitution.txt", "text/plain"),
          notes: "Plain-text working notes"
        }
      }
    end

    assert_redirected_to document_path(document)
    assert_equal 2, document.reload.current_version.version_number
    assert_equal "txt", document.current_version.file_format
  end

  test "chair can queue a conversion job and complete a real docx to pdf conversion" do
    sign_in_as members(:chair)

    post documents_path, params: {
      document: {
        title: "Running day brief",
        description: "Draft running day brief for conversion.",
        document_type_id: document_types(:general).id,
        document_category_id: document_categories(:operations).id,
        visibility: "members"
      },
      document_version: {
        file: fixture_file_upload("sample.docx", "application/vnd.openxmlformats-officedocument.wordprocessingml.document"),
        notes: "DOCX source"
      }
    }

    document = Document.order(:id).last

    assert_difference -> { DocumentConversion.count } do
      post document_document_conversions_path(document), params: {
        document_conversion: { target_format: "pdf" }
      }
    end

    conversion = DocumentConversion.order(:id).last

    assert_redirected_to document_path(document)
    assert_equal "pending", conversion.reload.status

    get settings_jobs_path
    assert_response :success
    assert_includes response.body, "DocumentConversionJob"

    assert_difference -> { Document.count } do
      conversion.perform!
    end

    assert_equal "completed", conversion.reload.status
    assert_equal "pdf", conversion.output_document.current_version.file_format
  end

  test "chair can add a document type in settings and use it immediately in uploads" do
    sign_in_as members(:chair)

    assert_difference -> { DocumentType.count } do
      post settings_document_types_path, params: {
        document_type: {
          name: "Running brief",
          code: "running_brief",
          description: "Operational briefing packs for event leads.",
          active: "1",
          system_default: "0",
          sort_order: "35"
        }
      }
    end

    get new_document_path

    assert_response :success
    assert_includes response.body, "Running brief"
  end

  test "document show explains when ai summaries are not ready" do
    sign_in_as members(:chair)

    post documents_path, params: {
      document: {
        title: "Member guide",
        description: "Simple text document for AI readiness messaging.",
        document_type_id: document_types(:general).id,
        document_category_id: document_categories(:people).id,
        visibility: "members"
      },
      document_version: {
        file: fixture_file_upload("constitution.txt", "text/plain"),
        notes: "Text source"
      }
    }

    document = Document.order(:id).last

    get document_path(document)

    assert_response :success
    assert_includes response.body, "Turn on AI in Settings before using document summaries."

    get settings_documents_path

    assert_response :success
    assert_includes response.body, "Document AI readiness"
  end

  private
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
