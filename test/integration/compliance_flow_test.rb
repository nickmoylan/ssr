require "test_helper"

class ComplianceFlowTest < ActionDispatch::IntegrationTest
  test "invalid constitution upload stays on the compliance dashboard with visible errors" do
    sign_in_as members(:chair)

    assert_no_difference -> { ConstitutionDocument.count } do
      post constitution_documents_path, params: {
        constitution_document: {
          version_label: "",
          effective_on: "",
          document: fixture_file_upload("sample.docx", "application/vnd.openxmlformats-officedocument.wordprocessingml.document")
        }
      }
    end

    assert_response :unprocessable_entity
    assert_includes response.body, "Current constitution"
  end

  test "chair uploads constitution, reviews findings, and creates an action item" do
    sign_in_as members(:chair)

    assert_difference -> { ConstitutionDocument.count } do
      post constitution_documents_path, params: {
        constitution_document: {
          version_label: "2026 Constitution",
          effective_on: "2026-01-01",
          document: fixture_file_upload("constitution.txt", "text/plain")
        }
      }
    end

    constitution_document = ConstitutionDocument.order(:id).last
    assert_redirected_to constitution_document_path(constitution_document)
    assert_equal "complete", constitution_document.reload.extraction_status
    assert_equal 4, constitution_document.constitution_clauses.count

    requirement = ComplianceRequirement.find_by!(code: "constitution_purpose_clause")
    clause = constitution_document.constitution_clauses.find_by!(clause_number: "1")

    post clause_mappings_path, params: {
      clause_mapping: {
        constitution_clause_id: clause.id,
        compliance_requirement_id: requirement.id,
        status: "aligned",
        rationale: "Purpose is explicit in clause 1."
      }
    }

    finding = organizations(:harbour).reload.compliance_findings.find_by!(compliance_requirement: requirement)
    assert_equal "aligned", finding.status

    get compliance_findings_path
    assert_response :success
    assert_includes response.body, "Requirement matrix"
    assert_includes response.body, "Constitution states the organisation&#39;s purpose"

    assert_difference -> { ActionItem.count } do
      post compliance_finding_compliance_action_path(finding), params: {
        action_item: {
          title: "Confirm constitution purpose wording",
          details: "Review the mapped purpose clause before the AGM pack is finalised.",
          owner_id: members(:chair).id,
          due_on: (Date.current + 14.days).to_s
        }
      }
    end

    assert_redirected_to compliance_finding_path(finding)
    assert finding.reload.action_item.present?
    assert_equal "Confirm constitution purpose wording", finding.action_item.title
  end

  test "chair can update a constitution document and refresh extracted findings" do
    sign_in_as members(:chair)

    post constitution_documents_path, params: {
      constitution_document: {
        version_label: "2026 Constitution",
        effective_on: "2026-01-01",
        document: fixture_file_upload("constitution.txt", "text/plain")
      }
    }

    constitution_document = ConstitutionDocument.order(:id).last

    patch constitution_document_path(constitution_document), params: {
      constitution_document: {
        version_label: "2026 Constitution (reviewed)",
        effective_on: "2026-01-01"
      }
    }

    assert_redirected_to constitution_document_path(constitution_document)
    assert_equal "2026 Constitution (reviewed)", constitution_document.reload.version_label

    post extract_clauses_constitution_document_path(constitution_document)
    assert_redirected_to constitution_document_path(constitution_document)
    assert_equal "complete", constitution_document.reload.extraction_status

    post refresh_findings_constitution_document_path(constitution_document)
    assert_redirected_to compliance_findings_path
  end
end
