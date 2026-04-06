# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_04_06_201000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "action_items", force: :cascade do |t|
    t.date "completed_on"
    t.datetime "created_at", null: false
    t.bigint "decision_id"
    t.text "details"
    t.date "due_on", null: false
    t.bigint "group_id"
    t.bigint "meeting_id"
    t.bigint "organization_id", null: false
    t.bigint "owner_id", null: false
    t.string "status", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["decision_id"], name: "index_action_items_on_decision_id"
    t.index ["group_id"], name: "index_action_items_on_group_id"
    t.index ["meeting_id"], name: "index_action_items_on_meeting_id"
    t.index ["organization_id"], name: "index_action_items_on_organization_id"
    t.index ["owner_id"], name: "index_action_items_on_owner_id"
  end

  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "agenda_items", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "description"
    t.bigint "linked_id"
    t.string "linked_type"
    t.bigint "meeting_id", null: false
    t.integer "position", default: 1, null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["linked_type", "linked_id"], name: "index_agenda_items_on_linked"
    t.index ["meeting_id", "position"], name: "index_agenda_items_on_meeting_id_and_position"
    t.index ["meeting_id"], name: "index_agenda_items_on_meeting_id"
  end

  create_table "agm_checklists", force: :cascade do |t|
    t.boolean "annual_report_attached", default: false, null: false
    t.boolean "conflicts_summary_generated", default: false, null: false
    t.datetime "created_at", null: false
    t.boolean "financial_statements_attached", default: false, null: false
    t.bigint "meeting_id", null: false
    t.datetime "updated_at", null: false
    t.index ["meeting_id"], name: "index_agm_checklists_on_meeting_id", unique: true
  end

  create_table "ai_runs", force: :cascade do |t|
    t.boolean "accepted", default: false, null: false
    t.datetime "accepted_at"
    t.string "assistant_name", null: false
    t.bigint "context_id", null: false
    t.string "context_type", null: false
    t.datetime "created_at", null: false
    t.boolean "edited", default: false, null: false
    t.jsonb "input_payload", default: {}, null: false
    t.bigint "organization_id", null: false
    t.jsonb "output_payload", default: {}, null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["context_type", "context_id"], name: "index_ai_runs_on_context_type_and_context_id"
    t.index ["organization_id", "assistant_name"], name: "index_ai_runs_on_organization_id_and_assistant_name"
    t.index ["organization_id"], name: "index_ai_runs_on_organization_id"
    t.index ["user_id"], name: "index_ai_runs_on_user_id"
  end

  create_table "ai_settings", force: :cascade do |t|
    t.boolean "analysis_enabled", default: false, null: false
    t.datetime "configured_at"
    t.datetime "created_at", null: false
    t.boolean "drafting_enabled", default: false, null: false
    t.boolean "enabled", default: false, null: false
    t.bigint "organization_id", null: false
    t.text "provider_api_key_ciphertext"
    t.string "provider_model", default: "gpt-4o-mini", null: false
    t.string "provider_name", default: "openai", null: false
    t.boolean "summaries_enabled", default: false, null: false
    t.datetime "updated_at", null: false
    t.index ["organization_id"], name: "index_ai_settings_on_organization_id", unique: true
  end

  create_table "annual_return_records", force: :cascade do |t|
    t.bigint "attached_document_id"
    t.datetime "created_at", null: false
    t.date "due_on", null: false
    t.text "notes"
    t.bigint "organization_id", null: false
    t.date "period_end", null: false
    t.date "period_start", null: false
    t.bigint "regulatory_filing_id"
    t.string "status", default: "upcoming", null: false
    t.date "submitted_on"
    t.datetime "updated_at", null: false
    t.index ["attached_document_id"], name: "index_annual_return_records_on_attached_document_id"
    t.index ["organization_id"], name: "index_annual_return_records_on_organization_id"
    t.index ["regulatory_filing_id"], name: "index_annual_return_records_on_regulatory_filing_id", unique: true
  end

  create_table "availability_responses", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "member_id", null: false
    t.text "notes"
    t.bigint "operational_event_id", null: false
    t.datetime "responded_at"
    t.string "status", null: false
    t.datetime "updated_at", null: false
    t.index ["member_id"], name: "index_availability_responses_on_member_id"
    t.index ["operational_event_id", "member_id"], name: "index_availability_responses_unique_member_per_event", unique: true
    t.index ["operational_event_id"], name: "index_availability_responses_on_operational_event_id"
  end

  create_table "branding_settings", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "display_label"
    t.bigint "organization_id", null: false
    t.string "publication_label", default: "Member update", null: false
    t.string "short_label"
    t.datetime "updated_at", null: false
    t.index ["organization_id"], name: "index_branding_settings_on_organization_id", unique: true
  end

  create_table "capture_sessions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "created_by_id", null: false
    t.string "device_label"
    t.text "draft_notes"
    t.datetime "ended_at"
    t.datetime "last_synced_at"
    t.bigint "meeting_id"
    t.bigint "organization_id", null: false
    t.datetime "started_at", null: false
    t.string "status", default: "draft", null: false
    t.string "sync_token"
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["created_by_id"], name: "index_capture_sessions_on_created_by_id"
    t.index ["meeting_id"], name: "index_capture_sessions_on_meeting_id"
    t.index ["organization_id"], name: "index_capture_sessions_on_organization_id"
    t.index ["sync_token"], name: "index_capture_sessions_on_sync_token", unique: true
  end

  create_table "clause_mappings", force: :cascade do |t|
    t.boolean "ai_generated", default: false, null: false
    t.bigint "compliance_requirement_id", null: false
    t.bigint "constitution_clause_id", null: false
    t.datetime "created_at", null: false
    t.text "rationale"
    t.datetime "reviewed_at"
    t.bigint "reviewed_by_id"
    t.string "status", null: false
    t.datetime "updated_at", null: false
    t.index ["compliance_requirement_id"], name: "index_clause_mappings_on_compliance_requirement_id"
    t.index ["constitution_clause_id", "compliance_requirement_id"], name: "index_clause_mappings_uniqueness", unique: true
    t.index ["constitution_clause_id"], name: "index_clause_mappings_on_constitution_clause_id"
    t.index ["reviewed_by_id"], name: "index_clause_mappings_on_reviewed_by_id"
  end

  create_table "communication_settings", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "default_reply_to_email"
    t.string "default_sender_email"
    t.string "default_sender_name"
    t.bigint "organization_id", null: false
    t.integer "update_warning_threshold_days", default: 30, null: false
    t.datetime "updated_at", null: false
    t.index ["organization_id"], name: "index_communication_settings_on_organization_id", unique: true
  end

  create_table "communication_templates", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.string "kind"
    t.string "name", null: false
    t.bigint "organization_id", null: false
    t.string "slug", null: false
    t.integer "sort_order", default: 0, null: false
    t.string "subject", null: false
    t.datetime "updated_at", null: false
    t.index ["organization_id", "kind"], name: "index_communication_templates_on_organization_id_and_kind"
    t.index ["organization_id", "name"], name: "index_communication_templates_on_organization_id_and_name", unique: true
    t.index ["organization_id", "slug"], name: "index_communication_templates_on_organization_id_and_slug", unique: true
    t.index ["organization_id"], name: "index_communication_templates_on_organization_id"
  end

  create_table "compliance_actions", force: :cascade do |t|
    t.bigint "action_item_id", null: false
    t.bigint "compliance_finding_id", null: false
    t.datetime "created_at", null: false
    t.bigint "organization_id", null: false
    t.datetime "updated_at", null: false
    t.index ["action_item_id"], name: "index_compliance_actions_on_action_item_id"
    t.index ["compliance_finding_id", "action_item_id"], name: "idx_on_compliance_finding_id_action_item_id_53a519d7da", unique: true
    t.index ["compliance_finding_id"], name: "index_compliance_actions_on_compliance_finding_id"
    t.index ["organization_id"], name: "index_compliance_actions_on_organization_id"
  end

  create_table "compliance_findings", force: :cascade do |t|
    t.bigint "compliance_requirement_id", null: false
    t.bigint "constitution_clause_id"
    t.datetime "created_at", null: false
    t.text "evidence"
    t.bigint "organization_id", null: false
    t.text "recommendation"
    t.datetime "reviewed_at"
    t.bigint "source_id"
    t.string "source_type"
    t.string "status", null: false
    t.text "summary", null: false
    t.datetime "updated_at", null: false
    t.index ["compliance_requirement_id"], name: "index_compliance_findings_on_compliance_requirement_id"
    t.index ["constitution_clause_id"], name: "index_compliance_findings_on_constitution_clause_id"
    t.index ["organization_id", "compliance_requirement_id"], name: "index_compliance_findings_uniqueness", unique: true
    t.index ["organization_id"], name: "index_compliance_findings_on_organization_id"
    t.index ["source_type", "source_id"], name: "index_compliance_findings_on_source_type_and_source_id"
  end

  create_table "compliance_frameworks", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.string "jurisdiction", null: false
    t.string "name", null: false
    t.string "slug", null: false
    t.datetime "updated_at", null: false
    t.string "version", null: false
    t.index ["slug"], name: "index_compliance_frameworks_on_slug", unique: true
  end

  create_table "compliance_requirements", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.string "category", null: false
    t.string "code", null: false
    t.datetime "created_at", null: false
    t.text "description", null: false
    t.string "evidence_type", null: false
    t.bigint "framework_id", null: false
    t.jsonb "metadata_json", default: {}, null: false
    t.string "rule_key"
    t.string "severity", null: false
    t.integer "sort_order", default: 0, null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["framework_id", "code"], name: "index_compliance_requirements_on_framework_id_and_code", unique: true
    t.index ["framework_id"], name: "index_compliance_requirements_on_framework_id"
  end

  create_table "compliance_settings", force: :cascade do |t|
    t.boolean "charities_pack_enabled", default: true, null: false
    t.integer "committee_meeting_frequency_days", default: 60, null: false
    t.integer "committee_quorum_count", default: 3, null: false
    t.datetime "created_at", null: false
    t.integer "default_reminder_window_days", default: 7, null: false
    t.integer "dispute_step_warning_days", default: 5, null: false
    t.integer "filing_warning_threshold_days", default: 30, null: false
    t.boolean "financial_membership_required_for_office", default: true, null: false
    t.boolean "financial_membership_required_for_voting", default: true, null: false
    t.integer "general_meeting_quorum_count", default: 10, null: false
    t.integer "governance_review_cycle_months", default: 12, null: false
    t.boolean "incorporated_societies_pack_enabled", default: true, null: false
    t.integer "officer_compliance_warning_days", default: 14, null: false
    t.bigint "organization_id", null: false
    t.datetime "updated_at", null: false
    t.integer "warning_threshold_days", default: 30, null: false
    t.index ["organization_id"], name: "index_compliance_settings_on_organization_id", unique: true
  end

  create_table "constitution_clauses", force: :cascade do |t|
    t.text "body", null: false
    t.string "clause_number", null: false
    t.bigint "constitution_document_id", null: false
    t.datetime "created_at", null: false
    t.string "heading"
    t.integer "page_number"
    t.integer "position", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["constitution_document_id", "clause_number"], name: "index_constitution_clauses_on_document_and_number", unique: true
    t.index ["constitution_document_id"], name: "index_constitution_clauses_on_constitution_document_id"
  end

  create_table "constitution_documents", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.date "effective_on", null: false
    t.datetime "extracted_at"
    t.text "extraction_error_message"
    t.string "extraction_status", default: "pending", null: false
    t.bigint "organization_id", null: false
    t.datetime "updated_at", null: false
    t.string "version_label", null: false
    t.index ["organization_id"], name: "index_constitution_documents_on_organization_id"
  end

  create_table "contact_person_records", force: :cascade do |t|
    t.text "address"
    t.datetime "created_at", null: false
    t.bigint "created_by_id"
    t.date "effective_on", null: false
    t.string "email", null: false
    t.date "ended_on"
    t.string "full_name", null: false
    t.bigint "member_id"
    t.bigint "organization_id", null: false
    t.string "phone"
    t.datetime "updated_at", null: false
    t.index ["created_by_id"], name: "index_contact_person_records_on_created_by_id"
    t.index ["member_id"], name: "index_contact_person_records_on_member_id"
    t.index ["organization_id"], name: "index_contact_person_records_on_organization_id"
  end

  create_table "decision_approvals", force: :cascade do |t|
    t.bigint "approver_id", null: false
    t.text "comment"
    t.datetime "created_at", null: false
    t.datetime "decided_at"
    t.bigint "decision_id", null: false
    t.bigint "organization_id", null: false
    t.string "status", null: false
    t.datetime "updated_at", null: false
    t.index ["approver_id"], name: "index_decision_approvals_on_approver_id"
    t.index ["decision_id", "approver_id"], name: "index_decision_approvals_on_decision_id_and_approver_id", unique: true
    t.index ["decision_id"], name: "index_decision_approvals_on_decision_id"
    t.index ["organization_id"], name: "index_decision_approvals_on_organization_id"
  end

  create_table "decisions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "creator_id", null: false
    t.date "decided_on"
    t.bigint "group_id"
    t.bigint "meeting_id"
    t.bigint "organization_id", null: false
    t.date "proposed_on", null: false
    t.boolean "requires_general_meeting", default: false, null: false
    t.string "status", null: false
    t.text "summary", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["creator_id"], name: "index_decisions_on_creator_id"
    t.index ["group_id"], name: "index_decisions_on_group_id"
    t.index ["meeting_id"], name: "index_decisions_on_meeting_id"
    t.index ["organization_id"], name: "index_decisions_on_organization_id"
  end

  create_table "dispute_decisions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "decided_at"
    t.bigint "decided_by_id"
    t.bigint "dispute_id", null: false
    t.text "notes"
    t.string "outcome", null: false
    t.text "rationale"
    t.datetime "updated_at", null: false
    t.index ["decided_by_id"], name: "index_dispute_decisions_on_decided_by_id"
    t.index ["dispute_id"], name: "index_dispute_decisions_on_dispute_id", unique: true
  end

  create_table "dispute_parties", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "dispute_id", null: false
    t.string "email"
    t.string "full_name"
    t.datetime "notified_at"
    t.bigint "party_id"
    t.string "party_type"
    t.datetime "responded_at"
    t.string "role_in_dispute", null: false
    t.datetime "updated_at", null: false
    t.index ["dispute_id"], name: "index_dispute_parties_on_dispute_id"
    t.index ["party_type", "party_id"], name: "index_dispute_parties_on_party_type_and_party_id"
  end

  create_table "dispute_steps", force: :cascade do |t|
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.bigint "created_by_id", null: false
    t.text "description"
    t.bigint "dispute_id", null: false
    t.date "due_on"
    t.datetime "last_reminder_sent_at"
    t.string "status", default: "pending", null: false
    t.string "step_type", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["created_by_id"], name: "index_dispute_steps_on_created_by_id"
    t.index ["dispute_id"], name: "index_dispute_steps_on_dispute_id"
  end

  create_table "disputes", force: :cascade do |t|
    t.datetime "closed_at"
    t.datetime "created_at", null: false
    t.bigint "created_by_id", null: false
    t.datetime "last_reminder_sent_at"
    t.datetime "opened_at", null: false
    t.bigint "organization_id", null: false
    t.bigint "source_id"
    t.string "source_type"
    t.string "status", default: "draft", null: false
    t.text "summary"
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["created_by_id"], name: "index_disputes_on_created_by_id"
    t.index ["organization_id"], name: "index_disputes_on_organization_id"
    t.index ["source_type", "source_id"], name: "index_disputes_on_source_type_and_source_id"
  end

  create_table "document_categories", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.string "code", null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.string "name", null: false
    t.bigint "organization_id", null: false
    t.integer "sort_order", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["organization_id", "code"], name: "index_document_categories_on_organization_id_and_code", unique: true
    t.index ["organization_id"], name: "index_document_categories_on_organization_id"
  end

  create_table "document_conversions", force: :cascade do |t|
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.text "error_message"
    t.bigint "organization_id", null: false
    t.bigint "output_document_id"
    t.bigint "requested_by_id", null: false
    t.bigint "source_document_id", null: false
    t.string "source_format", null: false
    t.bigint "source_version_id", null: false
    t.datetime "started_at"
    t.string "status", default: "pending", null: false
    t.string "target_format", null: false
    t.datetime "updated_at", null: false
    t.index ["organization_id"], name: "index_document_conversions_on_organization_id"
    t.index ["output_document_id"], name: "index_document_conversions_on_output_document_id"
    t.index ["requested_by_id"], name: "index_document_conversions_on_requested_by_id"
    t.index ["source_document_id"], name: "index_document_conversions_on_source_document_id"
    t.index ["source_version_id"], name: "index_document_conversions_on_source_version_id"
  end

  create_table "document_links", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "document_id", null: false
    t.bigint "linkable_id", null: false
    t.string "linkable_type", null: false
    t.string "relationship_type", null: false
    t.datetime "updated_at", null: false
    t.index ["document_id", "linkable_type", "linkable_id"], name: "index_document_links_uniqueness", unique: true
    t.index ["document_id"], name: "index_document_links_on_document_id"
    t.index ["linkable_type", "linkable_id"], name: "index_document_links_on_linkable_type_and_linkable_id"
  end

  create_table "document_settings", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "default_visibility", default: "committee_only", null: false
    t.bigint "organization_id", null: false
    t.datetime "updated_at", null: false
    t.index ["organization_id"], name: "index_document_settings_on_organization_id", unique: true
  end

  create_table "document_types", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.string "code", null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.string "name", null: false
    t.bigint "organization_id", null: false
    t.integer "sort_order", default: 0, null: false
    t.boolean "system_default", default: false, null: false
    t.datetime "updated_at", null: false
    t.index ["organization_id", "code"], name: "index_document_types_on_organization_id_and_code", unique: true
    t.index ["organization_id"], name: "index_document_types_on_organization_id"
  end

  create_table "document_versions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "document_id", null: false
    t.text "extracted_text"
    t.string "file_format", null: false
    t.text "notes"
    t.datetime "updated_at", null: false
    t.datetime "uploaded_at", null: false
    t.bigint "uploaded_by_id", null: false
    t.integer "version_number", null: false
    t.index ["document_id", "version_number"], name: "index_document_versions_on_document_id_and_version_number", unique: true
    t.index ["document_id"], name: "index_document_versions_on_document_id"
    t.index ["uploaded_by_id"], name: "index_document_versions_on_uploaded_by_id"
  end

  create_table "documents", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "current_version_id"
    t.text "description"
    t.bigint "document_category_id", null: false
    t.bigint "document_type_id", null: false
    t.jsonb "key_points_json", default: [], null: false
    t.bigint "organization_id", null: false
    t.text "summary"
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "uploaded_by_id", null: false
    t.string "visibility", null: false
    t.index ["current_version_id"], name: "index_documents_on_current_version_id"
    t.index ["document_category_id"], name: "index_documents_on_document_category_id"
    t.index ["document_type_id"], name: "index_documents_on_document_type_id"
    t.index ["organization_id"], name: "index_documents_on_organization_id"
    t.index ["uploaded_by_id"], name: "index_documents_on_uploaded_by_id"
  end

  create_table "email_settings", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "last_test_completed_at"
    t.text "last_test_message"
    t.string "last_test_recipient_email"
    t.datetime "last_test_requested_at"
    t.string "last_test_status", default: "never_run", null: false
    t.bigint "organization_id", null: false
    t.datetime "updated_at", null: false
    t.index ["organization_id"], name: "index_email_settings_on_organization_id", unique: true
  end

  create_table "finance_references", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "external_id", null: false
    t.string "label", null: false
    t.bigint "organization_id", null: false
    t.jsonb "payload_json", default: {}, null: false
    t.string "reference_type", null: false
    t.datetime "updated_at", null: false
    t.string "url"
    t.index ["organization_id", "reference_type", "external_id"], name: "index_finance_references_uniqueness", unique: true
    t.index ["organization_id"], name: "index_finance_references_on_organization_id"
  end

  create_table "finance_snapshots", force: :cascade do |t|
    t.date "as_of_date", null: false
    t.datetime "created_at", null: false
    t.datetime "fetched_at", null: false
    t.bigint "organization_id", null: false
    t.jsonb "payload_json", default: {}, null: false
    t.string "snapshot_type", null: false
    t.datetime "updated_at", null: false
    t.index ["organization_id", "snapshot_type", "as_of_date"], name: "index_finance_snapshots_uniqueness", unique: true
    t.index ["organization_id"], name: "index_finance_snapshots_on_organization_id"
  end

  create_table "financial_statement_records", force: :cascade do |t|
    t.bigint "attached_document_id"
    t.datetime "created_at", null: false
    t.text "notes"
    t.bigint "organization_id", null: false
    t.date "period_end", null: false
    t.date "period_start", null: false
    t.date "prepared_on"
    t.bigint "regulatory_filing_id"
    t.date "reviewed_on"
    t.string "status", default: "upcoming", null: false
    t.datetime "updated_at", null: false
    t.index ["attached_document_id"], name: "index_financial_statement_records_on_attached_document_id"
    t.index ["organization_id"], name: "index_financial_statement_records_on_organization_id"
    t.index ["regulatory_filing_id"], name: "index_financial_statement_records_on_regulatory_filing_id", unique: true
  end

  create_table "governance_rule_sets", force: :cascade do |t|
    t.boolean "active", default: false, null: false
    t.bigint "constitution_document_id"
    t.datetime "created_at", null: false
    t.date "derived_on", null: false
    t.bigint "organization_id", null: false
    t.datetime "updated_at", null: false
    t.string "version_label", null: false
    t.index ["constitution_document_id"], name: "index_governance_rule_sets_on_constitution_document_id"
    t.index ["organization_id", "active"], name: "index_governance_rule_sets_on_org_and_active"
    t.index ["organization_id"], name: "index_governance_rule_sets_on_organization_id"
  end

  create_table "governance_rules", force: :cascade do |t|
    t.string "code", null: false
    t.decimal "confidence", precision: 4, scale: 2
    t.datetime "created_at", null: false
    t.bigint "governance_rule_set_id", null: false
    t.string "rule_type", null: false
    t.bigint "source_clause_id"
    t.string "status", default: "proposed", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.jsonb "value_json", default: {}, null: false
    t.index ["governance_rule_set_id", "rule_type", "code"], name: "index_governance_rules_on_set_type_code", unique: true
    t.index ["governance_rule_set_id"], name: "index_governance_rules_on_governance_rule_set_id"
    t.index ["source_clause_id"], name: "index_governance_rules_on_source_clause_id"
  end

  create_table "group_memberships", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "group_id", null: false
    t.bigint "member_id", null: false
    t.bigint "organization_id", null: false
    t.string "title"
    t.datetime "updated_at", null: false
    t.index ["group_id", "member_id"], name: "index_group_memberships_on_group_id_and_member_id", unique: true
    t.index ["group_id"], name: "index_group_memberships_on_group_id"
    t.index ["member_id"], name: "index_group_memberships_on_member_id"
    t.index ["organization_id"], name: "index_group_memberships_on_organization_id"
  end

  create_table "groups", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.string "code"
    t.datetime "created_at", null: false
    t.text "description"
    t.string "kind", default: "working_group", null: false
    t.string "name", null: false
    t.bigint "organization_id", null: false
    t.integer "sort_order", default: 0, null: false
    t.boolean "subcommittee", default: false, null: false
    t.datetime "updated_at", null: false
    t.index ["organization_id", "code"], name: "index_groups_on_organization_id_and_code", unique: true
    t.index ["organization_id", "name"], name: "index_groups_on_organization_id_and_name", unique: true
    t.index ["organization_id"], name: "index_groups_on_organization_id"
  end

  create_table "information_requests", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "member_id", null: false
    t.bigint "organization_id", null: false
    t.text "request_text", null: false
    t.datetime "responded_at"
    t.text "response"
    t.string "status", default: "submitted", null: false
    t.datetime "updated_at", null: false
    t.index ["member_id"], name: "index_information_requests_on_member_id"
    t.index ["organization_id"], name: "index_information_requests_on_organization_id"
  end

  create_table "integration_settings", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "default_meeting_provider", default: "zoom", null: false
    t.bigint "organization_id", null: false
    t.datetime "teams_connected_at"
    t.datetime "teams_last_checked_at"
    t.boolean "teams_launch_enabled", default: true, null: false
    t.text "teams_notes"
    t.string "teams_status", default: "not_configured", null: false
    t.datetime "updated_at", null: false
    t.datetime "xero_connected_at"
    t.datetime "xero_last_checked_at"
    t.text "xero_notes"
    t.string "xero_status", default: "not_configured", null: false
    t.string "xero_tenant_name"
    t.datetime "zoom_connected_at"
    t.datetime "zoom_last_checked_at"
    t.boolean "zoom_launch_enabled", default: true, null: false
    t.text "zoom_notes"
    t.string "zoom_status", default: "not_configured", null: false
    t.index ["organization_id"], name: "index_integration_settings_on_organization_id", unique: true
  end

  create_table "interest_disclosures", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.date "disclosed_on", null: false
    t.string "interest_type", null: false
    t.bigint "member_id", null: false
    t.text "notes"
    t.bigint "organization_id", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["member_id"], name: "index_interest_disclosures_on_member_id"
    t.index ["organization_id"], name: "index_interest_disclosures_on_organization_id"
  end

  create_table "interest_register_entries", force: :cascade do |t|
    t.text "action_taken"
    t.datetime "created_at", null: false
    t.bigint "interest_disclosure_id", null: false
    t.bigint "organization_id", null: false
    t.boolean "recusal_recorded", default: false, null: false
    t.boolean "recusal_required", default: false, null: false
    t.bigint "related_id"
    t.string "related_type"
    t.datetime "updated_at", null: false
    t.index ["interest_disclosure_id"], name: "index_interest_register_entries_on_interest_disclosure_id"
    t.index ["organization_id"], name: "index_interest_register_entries_on_organization_id"
    t.index ["related_type", "related_id"], name: "index_interest_register_entries_on_related_type_and_related_id"
  end

  create_table "meeting_attendances", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "meeting_id", null: false
    t.bigint "member_id", null: false
    t.text "notes"
    t.bigint "organization_id", null: false
    t.boolean "present", default: true, null: false
    t.bigint "proxy_for_member_id"
    t.datetime "updated_at", null: false
    t.index ["meeting_id", "member_id"], name: "index_meeting_attendances_on_meeting_id_and_member_id", unique: true
    t.index ["meeting_id", "proxy_for_member_id"], name: "index_meeting_attendances_on_meeting_and_proxy_for_member", unique: true, where: "(proxy_for_member_id IS NOT NULL)"
    t.index ["meeting_id"], name: "index_meeting_attendances_on_meeting_id"
    t.index ["member_id"], name: "index_meeting_attendances_on_member_id"
    t.index ["organization_id"], name: "index_meeting_attendances_on_organization_id"
    t.index ["proxy_for_member_id"], name: "index_meeting_attendances_on_proxy_for_member_id"
  end

  create_table "meeting_inputs", force: :cascade do |t|
    t.bigint "capture_session_id", null: false
    t.datetime "captured_at", null: false
    t.bigint "captured_by_id", null: false
    t.text "content", null: false
    t.datetime "created_at", null: false
    t.string "input_kind", default: "note", null: false
    t.bigint "organization_id", null: false
    t.integer "position", default: 1, null: false
    t.datetime "updated_at", null: false
    t.index ["capture_session_id", "position"], name: "index_meeting_inputs_on_capture_session_id_and_position"
    t.index ["capture_session_id"], name: "index_meeting_inputs_on_capture_session_id"
    t.index ["captured_by_id"], name: "index_meeting_inputs_on_captured_by_id"
    t.index ["organization_id"], name: "index_meeting_inputs_on_organization_id"
  end

  create_table "meeting_links", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "created_by_id", null: false
    t.datetime "ends_at"
    t.string "external_meeting_id"
    t.string "host_url"
    t.string "join_url", null: false
    t.bigint "linkable_id", null: false
    t.string "linkable_type", null: false
    t.jsonb "metadata_json", default: {}, null: false
    t.bigint "organization_id", null: false
    t.string "provider", null: false
    t.datetime "starts_at"
    t.string "status", default: "active", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["created_by_id"], name: "index_meeting_links_on_created_by_id"
    t.index ["linkable_type", "linkable_id"], name: "index_meeting_links_on_linkable"
    t.index ["linkable_type", "linkable_id"], name: "index_meeting_links_on_linkable_type_and_linkable_id", unique: true
    t.index ["organization_id", "provider"], name: "index_meeting_links_on_organization_id_and_provider"
    t.index ["organization_id"], name: "index_meeting_links_on_organization_id"
  end

  create_table "meeting_recordings", force: :cascade do |t|
    t.bigint "capture_session_id", null: false
    t.datetime "created_at", null: false
    t.integer "duration_seconds"
    t.text "error_message"
    t.bigint "organization_id", null: false
    t.datetime "recorded_at"
    t.string "source_kind", default: "uploaded", null: false
    t.string "status", default: "saved", null: false
    t.datetime "updated_at", null: false
    t.datetime "uploaded_at"
    t.bigint "uploaded_by_id", null: false
    t.index ["capture_session_id"], name: "index_meeting_recordings_on_capture_session_id"
    t.index ["organization_id"], name: "index_meeting_recordings_on_organization_id"
    t.index ["uploaded_by_id"], name: "index_meeting_recordings_on_uploaded_by_id"
  end

  create_table "meeting_transcripts", force: :cascade do |t|
    t.bigint "capture_session_id", null: false
    t.text "content"
    t.datetime "created_at", null: false
    t.text "error_message"
    t.bigint "meeting_recording_id", null: false
    t.bigint "organization_id", null: false
    t.string "provider_name"
    t.jsonb "raw_payload_json", default: {}, null: false
    t.integer "retry_count", default: 0, null: false
    t.string "status", default: "pending", null: false
    t.datetime "transcribed_at"
    t.datetime "updated_at", null: false
    t.index ["capture_session_id"], name: "index_meeting_transcripts_on_capture_session_id"
    t.index ["meeting_recording_id"], name: "index_meeting_transcripts_on_meeting_recording_id"
    t.index ["organization_id"], name: "index_meeting_transcripts_on_organization_id"
  end

  create_table "meetings", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "group_id"
    t.date "held_on", null: false
    t.string "location"
    t.string "meeting_kind", default: "committee", null: false
    t.text "notes"
    t.bigint "organization_id", null: false
    t.integer "quorum_override"
    t.string "status", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["group_id"], name: "index_meetings_on_group_id"
    t.index ["organization_id"], name: "index_meetings_on_organization_id"
  end

  create_table "members", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.string "financial_status", default: "financial", null: false
    t.date "financial_status_updated_on"
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.text "notes"
    t.bigint "organization_id", null: false
    t.string "phone"
    t.string "status", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id"
    t.index ["organization_id", "email"], name: "index_members_on_organization_id_and_email", unique: true
    t.index ["organization_id"], name: "index_members_on_organization_id"
    t.index ["user_id"], name: "index_members_on_user_id"
  end

  create_table "membership_classes", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.string "code"
    t.datetime "created_at", null: false
    t.text "description"
    t.boolean "eligible_for_office", default: false, null: false
    t.string "name", null: false
    t.bigint "organization_id", null: false
    t.boolean "receives_publications", default: true, null: false
    t.integer "sort_order", default: 0, null: false
    t.boolean "system_default", default: false, null: false
    t.datetime "updated_at", null: false
    t.boolean "voting_rights", default: false, null: false
    t.index ["organization_id", "code"], name: "index_membership_classes_on_organization_id_and_code", unique: true
    t.index ["organization_id", "name"], name: "index_membership_classes_on_organization_id_and_name", unique: true
    t.index ["organization_id"], name: "index_membership_classes_on_organization_id"
  end

  create_table "memberships", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.date "ends_on"
    t.bigint "member_id", null: false
    t.bigint "membership_class_id", null: false
    t.bigint "organization_id", null: false
    t.date "starts_on", null: false
    t.string "status", null: false
    t.datetime "updated_at", null: false
    t.index ["member_id"], name: "index_memberships_on_member_id"
    t.index ["membership_class_id"], name: "index_memberships_on_membership_class_id"
    t.index ["organization_id"], name: "index_memberships_on_organization_id"
  end

  create_table "minute_entries", force: :cascade do |t|
    t.bigint "action_item_id"
    t.text "content", null: false
    t.datetime "created_at", null: false
    t.bigint "decision_id"
    t.bigint "meeting_id", null: false
    t.bigint "organization_id", null: false
    t.integer "position", null: false
    t.string "section_type", default: "discussion", null: false
    t.datetime "updated_at", null: false
    t.index ["action_item_id"], name: "index_minute_entries_on_action_item_id"
    t.index ["decision_id"], name: "index_minute_entries_on_decision_id"
    t.index ["meeting_id"], name: "index_minute_entries_on_meeting_id"
    t.index ["organization_id"], name: "index_minute_entries_on_organization_id"
  end

  create_table "minute_records", force: :cascade do |t|
    t.text "actions_text"
    t.bigint "approval_decision_id"
    t.datetime "approved_at"
    t.bigint "approved_by_meeting_id"
    t.bigint "capture_session_id"
    t.datetime "circulated_at"
    t.datetime "corrected_at"
    t.bigint "corrected_from_id"
    t.text "correction_reason"
    t.datetime "created_at", null: false
    t.bigint "created_by_id", null: false
    t.text "decisions_text"
    t.text "discussion_text"
    t.bigint "meeting_id", null: false
    t.bigint "organization_id", null: false
    t.jsonb "source_payload_json", default: {}, null: false
    t.string "state", default: "draft", null: false
    t.text "summary"
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.integer "version_number", default: 1, null: false
    t.index ["approval_decision_id"], name: "index_minute_records_on_approval_decision_id"
    t.index ["approved_by_meeting_id"], name: "index_minute_records_on_approved_by_meeting_id"
    t.index ["capture_session_id"], name: "index_minute_records_on_capture_session_id"
    t.index ["corrected_from_id"], name: "index_minute_records_on_corrected_from_id"
    t.index ["created_by_id"], name: "index_minute_records_on_created_by_id"
    t.index ["meeting_id", "version_number"], name: "index_minute_records_on_meeting_id_and_version_number", unique: true
    t.index ["meeting_id"], name: "index_minute_records_on_meeting_id"
    t.index ["organization_id"], name: "index_minute_records_on_organization_id"
  end

  create_table "notifications", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "message", null: false
    t.jsonb "metadata_json", default: {}, null: false
    t.string "notification_type", null: false
    t.bigint "organization_id", null: false
    t.datetime "read_at"
    t.bigint "source_id"
    t.string "source_type"
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["organization_id"], name: "index_notifications_on_organization_id"
    t.index ["source_type", "source_id"], name: "index_notifications_on_source"
    t.index ["user_id", "notification_type"], name: "index_notifications_on_user_id_and_notification_type"
    t.index ["user_id", "read_at"], name: "index_notifications_on_user_id_and_read_at"
    t.index ["user_id"], name: "index_notifications_on_user_id"
  end

  create_table "officer_appointments", force: :cascade do |t|
    t.date "appointed_on", null: false
    t.datetime "compliance_reminder_sent_at"
    t.date "consent_on"
    t.datetime "created_at", null: false
    t.date "disqualification_checked_on"
    t.text "eligibility_notes"
    t.bigint "member_id", null: false
    t.text "notes"
    t.bigint "organization_id", null: false
    t.date "qualification_certified_on"
    t.string "qualification_status", default: "pending", null: false
    t.bigint "role_definition_id", null: false
    t.string "status", default: "active", null: false
    t.date "term_ended_on"
    t.date "term_started_on", null: false
    t.datetime "updated_at", null: false
    t.index ["member_id"], name: "index_officer_appointments_on_member_id"
    t.index ["organization_id"], name: "index_officer_appointments_on_organization_id"
    t.index ["role_definition_id"], name: "index_officer_appointments_on_role_definition_id"
  end

  create_table "operational_events", force: :cascade do |t|
    t.datetime "assignment_notifications_sent_at"
    t.datetime "availability_requested_at"
    t.datetime "created_at", null: false
    t.datetime "ends_at", null: false
    t.string "event_type", null: false
    t.bigint "group_id"
    t.text "notes"
    t.bigint "organization_id", null: false
    t.datetime "reminder_sent_at"
    t.datetime "starts_at", null: false
    t.string "status", default: "draft", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["group_id"], name: "index_operational_events_on_group_id"
    t.index ["organization_id", "starts_at"], name: "index_operational_events_on_organization_id_and_starts_at"
    t.index ["organization_id", "status"], name: "index_operational_events_on_organization_id_and_status"
    t.index ["organization_id"], name: "index_operational_events_on_organization_id"
  end

  create_table "operational_requirements", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "operational_event_id", null: false
    t.bigint "operational_role_definition_id", null: false
    t.integer "required_count", default: 1, null: false
    t.datetime "updated_at", null: false
    t.index ["operational_event_id", "operational_role_definition_id"], name: "index_operational_requirements_unique_role_per_event", unique: true
    t.index ["operational_event_id"], name: "index_operational_requirements_on_operational_event_id"
    t.index ["operational_role_definition_id"], name: "idx_on_operational_role_definition_id_b266bfd53a"
  end

  create_table "operational_role_definitions", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.string "code", null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.string "name", null: false
    t.bigint "organization_id", null: false
    t.integer "sort_order", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["organization_id", "code"], name: "index_operational_role_definitions_on_organization_id_and_code", unique: true
    t.index ["organization_id", "name"], name: "index_operational_role_definitions_on_organization_id_and_name", unique: true
    t.index ["organization_id"], name: "index_operational_role_definitions_on_organization_id"
  end

  create_table "organization_memberships", force: :cascade do |t|
    t.datetime "accepted_at"
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "invited_at"
    t.bigint "member_id"
    t.bigint "organization_id", null: false
    t.string "role", default: "member", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["member_id"], name: "index_organization_memberships_on_member_id"
    t.index ["organization_id"], name: "index_organization_memberships_on_organization_id"
    t.index ["user_id", "organization_id"], name: "index_org_memberships_on_user_and_org", unique: true
    t.index ["user_id"], name: "index_organization_memberships_on_user_id"
  end

  create_table "organizations", force: :cascade do |t|
    t.date "balance_date"
    t.string "charities_registration_number"
    t.datetime "created_at", null: false
    t.string "incorporated_society_number"
    t.string "legal_name"
    t.string "name", null: false
    t.text "postal_address"
    t.string "primary_contact_email"
    t.string "primary_contact_phone"
    t.string "slug", null: false
    t.string "timezone", null: false
    t.datetime "updated_at", null: false
    t.index ["slug"], name: "index_organizations_on_slug", unique: true
  end

  create_table "registered_office_records", force: :cascade do |t|
    t.text "address", null: false
    t.datetime "created_at", null: false
    t.bigint "created_by_id"
    t.date "effective_on", null: false
    t.date "ended_on"
    t.bigint "organization_id", null: false
    t.datetime "updated_at", null: false
    t.index ["created_by_id"], name: "index_registered_office_records_on_created_by_id"
    t.index ["organization_id"], name: "index_registered_office_records_on_organization_id"
  end

  create_table "regulatory_filings", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.date "due_on", null: false
    t.string "filing_type", null: false
    t.datetime "last_reminder_sent_at"
    t.text "notes"
    t.bigint "organization_id", null: false
    t.date "period_end", null: false
    t.date "period_start", null: false
    t.string "reference_number"
    t.string "status", default: "upcoming", null: false
    t.date "submitted_on"
    t.datetime "updated_at", null: false
    t.index ["organization_id"], name: "index_regulatory_filings_on_organization_id"
  end

  create_table "role_assignments", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.date "ends_on"
    t.bigint "member_id", null: false
    t.text "notes"
    t.bigint "organization_id", null: false
    t.bigint "role_definition_id", null: false
    t.date "starts_on", null: false
    t.datetime "updated_at", null: false
    t.index ["member_id"], name: "index_role_assignments_on_member_id"
    t.index ["organization_id"], name: "index_role_assignments_on_organization_id"
    t.index ["role_definition_id"], name: "index_role_assignments_on_role_definition_id"
  end

  create_table "role_definitions", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.boolean "appointable", default: true, null: false
    t.string "canonical_kind"
    t.string "category", null: false
    t.string "code"
    t.datetime "created_at", null: false
    t.text "description"
    t.boolean "elected", default: false, null: false
    t.string "name", null: false
    t.boolean "officer_role", default: false, null: false
    t.bigint "organization_id", null: false
    t.integer "sort_order", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["organization_id", "code"], name: "index_role_definitions_on_organization_id_and_code", unique: true
    t.index ["organization_id", "name"], name: "index_role_definitions_on_organization_id_and_name", unique: true
    t.index ["organization_id"], name: "index_role_definitions_on_organization_id"
  end

  create_table "roster_assignments", force: :cascade do |t|
    t.datetime "assigned_at"
    t.datetime "created_at", null: false
    t.bigint "member_id", null: false
    t.text "note"
    t.bigint "operational_event_id", null: false
    t.bigint "operational_role_definition_id", null: false
    t.datetime "responded_at"
    t.string "status", default: "assigned", null: false
    t.datetime "updated_at", null: false
    t.index ["member_id"], name: "index_roster_assignments_on_member_id"
    t.index ["operational_event_id", "operational_role_definition_id", "member_id"], name: "index_roster_assignments_unique_member_role_per_event", unique: true
    t.index ["operational_event_id"], name: "index_roster_assignments_on_operational_event_id"
    t.index ["operational_role_definition_id"], name: "index_roster_assignments_on_operational_role_definition_id"
  end

  create_table "system_errors", force: :cascade do |t|
    t.text "backtrace_excerpt"
    t.jsonb "context_json", default: {}, null: false
    t.datetime "created_at", null: false
    t.string "environment", null: false
    t.string "error_class", null: false
    t.string "fingerprint", null: false
    t.datetime "first_seen_at", null: false
    t.datetime "last_seen_at", null: false
    t.text "message", null: false
    t.string "module_name", null: false
    t.integer "occurrences_count", default: 1, null: false
    t.bigint "organization_id"
    t.string "severity", null: false
    t.bigint "source_id"
    t.string "source_type"
    t.string "status", default: "open", null: false
    t.datetime "updated_at", null: false
    t.index ["fingerprint"], name: "index_system_errors_on_fingerprint", unique: true
    t.index ["module_name"], name: "index_system_errors_on_module_name"
    t.index ["organization_id", "last_seen_at"], name: "index_system_errors_on_organization_id_and_last_seen_at"
    t.index ["organization_id"], name: "index_system_errors_on_organization_id"
    t.index ["status", "severity"], name: "index_system_errors_on_status_and_severity"
  end

  create_table "update_audiences", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "group_id"
    t.string "kind", null: false
    t.bigint "organization_id", null: false
    t.bigint "update_id", null: false
    t.datetime "updated_at", null: false
    t.index ["group_id"], name: "index_update_audiences_on_group_id"
    t.index ["organization_id"], name: "index_update_audiences_on_organization_id"
    t.index ["update_id", "kind", "group_id"], name: "index_update_audiences_on_update_id_and_kind_and_group_id", unique: true
    t.index ["update_id"], name: "index_update_audiences_on_update_id"
  end

  create_table "update_deliveries", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.text "error_message"
    t.bigint "member_id", null: false
    t.bigint "organization_id", null: false
    t.datetime "sent_at"
    t.string "status", null: false
    t.bigint "update_id", null: false
    t.datetime "updated_at", null: false
    t.index ["member_id"], name: "index_update_deliveries_on_member_id"
    t.index ["organization_id", "status"], name: "index_update_deliveries_on_organization_id_and_status"
    t.index ["organization_id"], name: "index_update_deliveries_on_organization_id"
    t.index ["update_id", "member_id"], name: "index_update_deliveries_on_update_id_and_member_id", unique: true
    t.index ["update_id"], name: "index_update_deliveries_on_update_id"
  end

  create_table "updates", force: :cascade do |t|
    t.text "body", null: false
    t.bigint "communication_template_id"
    t.datetime "created_at", null: false
    t.string "delivery_channel", null: false
    t.bigint "organization_id", null: false
    t.datetime "published_at"
    t.bigint "publisher_id"
    t.string "status", null: false
    t.string "subject", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["communication_template_id"], name: "index_updates_on_communication_template_id"
    t.index ["organization_id", "published_at"], name: "index_updates_on_organization_id_and_published_at"
    t.index ["organization_id", "status"], name: "index_updates_on_organization_id_and_status"
    t.index ["organization_id"], name: "index_updates_on_organization_id"
    t.index ["publisher_id"], name: "index_updates_on_publisher_id"
  end

  create_table "users", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.string "name", null: false
    t.string "password_digest", null: false
    t.datetime "updated_at", null: false
    t.index "lower((email)::text)", name: "index_users_on_lower_email", unique: true
  end

  create_table "xero_connections", force: :cascade do |t|
    t.datetime "connected_at", null: false
    t.datetime "created_at", null: false
    t.datetime "disconnected_at"
    t.bigint "organization_id", null: false
    t.string "scopes", default: [], null: false, array: true
    t.string "tenant_id", null: false
    t.string "tenant_name"
    t.datetime "token_expires_at"
    t.text "token_payload_ciphertext"
    t.datetime "updated_at", null: false
    t.datetime "webhook_verified_at"
    t.index ["organization_id", "tenant_id"], name: "index_xero_connections_on_organization_id_and_tenant_id", unique: true
    t.index ["organization_id"], name: "index_xero_connections_on_organization_id"
  end

  add_foreign_key "action_items", "decisions"
  add_foreign_key "action_items", "groups"
  add_foreign_key "action_items", "meetings"
  add_foreign_key "action_items", "members", column: "owner_id"
  add_foreign_key "action_items", "organizations"
  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "agenda_items", "meetings"
  add_foreign_key "agm_checklists", "meetings"
  add_foreign_key "ai_runs", "members", column: "user_id"
  add_foreign_key "ai_runs", "organizations"
  add_foreign_key "ai_settings", "organizations"
  add_foreign_key "annual_return_records", "documents", column: "attached_document_id"
  add_foreign_key "annual_return_records", "organizations"
  add_foreign_key "annual_return_records", "regulatory_filings"
  add_foreign_key "availability_responses", "members"
  add_foreign_key "availability_responses", "operational_events"
  add_foreign_key "branding_settings", "organizations"
  add_foreign_key "capture_sessions", "meetings"
  add_foreign_key "capture_sessions", "members", column: "created_by_id"
  add_foreign_key "capture_sessions", "organizations"
  add_foreign_key "clause_mappings", "compliance_requirements"
  add_foreign_key "clause_mappings", "constitution_clauses"
  add_foreign_key "clause_mappings", "members", column: "reviewed_by_id"
  add_foreign_key "communication_settings", "organizations"
  add_foreign_key "communication_templates", "organizations"
  add_foreign_key "compliance_actions", "action_items"
  add_foreign_key "compliance_actions", "compliance_findings"
  add_foreign_key "compliance_actions", "organizations"
  add_foreign_key "compliance_findings", "compliance_requirements"
  add_foreign_key "compliance_findings", "constitution_clauses"
  add_foreign_key "compliance_findings", "organizations"
  add_foreign_key "compliance_requirements", "compliance_frameworks", column: "framework_id"
  add_foreign_key "compliance_settings", "organizations"
  add_foreign_key "constitution_clauses", "constitution_documents"
  add_foreign_key "constitution_documents", "organizations"
  add_foreign_key "contact_person_records", "members"
  add_foreign_key "contact_person_records", "members", column: "created_by_id"
  add_foreign_key "contact_person_records", "organizations"
  add_foreign_key "decision_approvals", "decisions"
  add_foreign_key "decision_approvals", "members", column: "approver_id"
  add_foreign_key "decision_approvals", "organizations"
  add_foreign_key "decisions", "groups"
  add_foreign_key "decisions", "meetings"
  add_foreign_key "decisions", "members", column: "creator_id"
  add_foreign_key "decisions", "organizations"
  add_foreign_key "dispute_decisions", "disputes"
  add_foreign_key "dispute_decisions", "members", column: "decided_by_id"
  add_foreign_key "dispute_parties", "disputes"
  add_foreign_key "dispute_steps", "disputes"
  add_foreign_key "dispute_steps", "members", column: "created_by_id"
  add_foreign_key "disputes", "members", column: "created_by_id"
  add_foreign_key "disputes", "organizations"
  add_foreign_key "document_categories", "organizations"
  add_foreign_key "document_conversions", "document_versions", column: "source_version_id"
  add_foreign_key "document_conversions", "documents", column: "output_document_id"
  add_foreign_key "document_conversions", "documents", column: "source_document_id"
  add_foreign_key "document_conversions", "members", column: "requested_by_id"
  add_foreign_key "document_conversions", "organizations"
  add_foreign_key "document_links", "documents"
  add_foreign_key "document_settings", "organizations"
  add_foreign_key "document_types", "organizations"
  add_foreign_key "document_versions", "documents"
  add_foreign_key "document_versions", "members", column: "uploaded_by_id"
  add_foreign_key "documents", "document_categories"
  add_foreign_key "documents", "document_types"
  add_foreign_key "documents", "document_versions", column: "current_version_id"
  add_foreign_key "documents", "members", column: "uploaded_by_id"
  add_foreign_key "documents", "organizations"
  add_foreign_key "email_settings", "organizations"
  add_foreign_key "finance_references", "organizations"
  add_foreign_key "finance_snapshots", "organizations"
  add_foreign_key "financial_statement_records", "documents", column: "attached_document_id"
  add_foreign_key "financial_statement_records", "organizations"
  add_foreign_key "financial_statement_records", "regulatory_filings"
  add_foreign_key "governance_rule_sets", "constitution_documents"
  add_foreign_key "governance_rule_sets", "organizations"
  add_foreign_key "governance_rules", "constitution_clauses", column: "source_clause_id"
  add_foreign_key "governance_rules", "governance_rule_sets"
  add_foreign_key "group_memberships", "groups"
  add_foreign_key "group_memberships", "members"
  add_foreign_key "group_memberships", "organizations"
  add_foreign_key "groups", "organizations"
  add_foreign_key "information_requests", "members"
  add_foreign_key "information_requests", "organizations"
  add_foreign_key "integration_settings", "organizations"
  add_foreign_key "interest_disclosures", "members"
  add_foreign_key "interest_disclosures", "organizations"
  add_foreign_key "interest_register_entries", "interest_disclosures"
  add_foreign_key "interest_register_entries", "organizations"
  add_foreign_key "meeting_attendances", "meetings"
  add_foreign_key "meeting_attendances", "members"
  add_foreign_key "meeting_attendances", "members", column: "proxy_for_member_id"
  add_foreign_key "meeting_attendances", "organizations"
  add_foreign_key "meeting_inputs", "capture_sessions"
  add_foreign_key "meeting_inputs", "members", column: "captured_by_id"
  add_foreign_key "meeting_inputs", "organizations"
  add_foreign_key "meeting_links", "members", column: "created_by_id"
  add_foreign_key "meeting_links", "organizations"
  add_foreign_key "meeting_recordings", "capture_sessions"
  add_foreign_key "meeting_recordings", "members", column: "uploaded_by_id"
  add_foreign_key "meeting_recordings", "organizations"
  add_foreign_key "meeting_transcripts", "capture_sessions"
  add_foreign_key "meeting_transcripts", "meeting_recordings"
  add_foreign_key "meeting_transcripts", "organizations"
  add_foreign_key "meetings", "groups"
  add_foreign_key "meetings", "organizations"
  add_foreign_key "members", "organizations"
  add_foreign_key "members", "users"
  add_foreign_key "membership_classes", "organizations"
  add_foreign_key "memberships", "members"
  add_foreign_key "memberships", "membership_classes"
  add_foreign_key "memberships", "organizations"
  add_foreign_key "minute_entries", "action_items"
  add_foreign_key "minute_entries", "decisions"
  add_foreign_key "minute_entries", "meetings"
  add_foreign_key "minute_entries", "organizations"
  add_foreign_key "minute_records", "capture_sessions"
  add_foreign_key "minute_records", "decisions", column: "approval_decision_id"
  add_foreign_key "minute_records", "meetings"
  add_foreign_key "minute_records", "meetings", column: "approved_by_meeting_id"
  add_foreign_key "minute_records", "members", column: "created_by_id"
  add_foreign_key "minute_records", "minute_records", column: "corrected_from_id"
  add_foreign_key "minute_records", "organizations"
  add_foreign_key "notifications", "members", column: "user_id"
  add_foreign_key "notifications", "organizations"
  add_foreign_key "officer_appointments", "members"
  add_foreign_key "officer_appointments", "organizations"
  add_foreign_key "officer_appointments", "role_definitions"
  add_foreign_key "operational_events", "groups"
  add_foreign_key "operational_events", "organizations"
  add_foreign_key "operational_requirements", "operational_events"
  add_foreign_key "operational_requirements", "operational_role_definitions"
  add_foreign_key "operational_role_definitions", "organizations"
  add_foreign_key "organization_memberships", "members"
  add_foreign_key "organization_memberships", "organizations"
  add_foreign_key "organization_memberships", "users"
  add_foreign_key "registered_office_records", "members", column: "created_by_id"
  add_foreign_key "registered_office_records", "organizations"
  add_foreign_key "regulatory_filings", "organizations"
  add_foreign_key "role_assignments", "members"
  add_foreign_key "role_assignments", "organizations"
  add_foreign_key "role_assignments", "role_definitions"
  add_foreign_key "role_definitions", "organizations"
  add_foreign_key "roster_assignments", "members"
  add_foreign_key "roster_assignments", "operational_events"
  add_foreign_key "roster_assignments", "operational_role_definitions"
  add_foreign_key "system_errors", "organizations"
  add_foreign_key "update_audiences", "groups"
  add_foreign_key "update_audiences", "organizations"
  add_foreign_key "update_audiences", "updates"
  add_foreign_key "update_deliveries", "members"
  add_foreign_key "update_deliveries", "organizations"
  add_foreign_key "update_deliveries", "updates"
  add_foreign_key "updates", "communication_templates"
  add_foreign_key "updates", "members", column: "publisher_id"
  add_foreign_key "updates", "organizations"
  add_foreign_key "xero_connections", "organizations"
end
