class AiRunsController < ApplicationController
  before_action :require_people_management!
  before_action :set_ai_run, only: %i[show update]

  def create
    assistant_name = params[:assistant_name]
    context = nil
    ensure_assistant_ready!(assistant_name)
    context = find_context(params[:context_type], params[:context_id])
    output_payload = run_assistant(assistant_name, context)
    ai_run = current_organization.ai_runs.create!(
      user: current_member,
      assistant_name:,
      context_type: params[:context_type],
      context_id: params[:context_id],
      input_payload: input_payload_for(assistant_name),
      output_payload:
    )

    redirect_to ai_run, notice: "AI output is ready for review."
  rescue Ai::UnavailableError => error
    redirect_back fallback_location: dashboard_path, alert: error.message
  rescue ActiveRecord::RecordNotFound
    raise
  rescue StandardError => error
    SystemError.capture!(
      error:,
      module_name: "ai.#{params[:assistant_name]}",
      severity: "error",
      organization: current_organization,
      source: context,
      context: { assistant_name: params[:assistant_name], context_type: params[:context_type], context_id: params[:context_id] }
    )
    redirect_back fallback_location: dashboard_path, alert: "AI assist could not complete that request."
  end

  def show
    @context_record = find_context(@ai_run.context_type, @ai_run.context_id)
    @members = current_organization.members.active.alphabetically if @ai_run.assistant_name == "action_extractor"
    @members = current_organization.members.active.alphabetically if @ai_run.assistant_name == "governance_gap_analyzer"
    @members = current_organization.members.active.alphabetically if @ai_run.assistant_name == "meeting_reconstructor"
    @meeting_options = current_organization.meetings.reverse_chronologically if @ai_run.assistant_name == "meeting_reconstructor"
    @groups = settings_resolver.available_groups if @ai_run.assistant_name == "update_writer"
    @requirement_lookup = ComplianceRequirement.for_organization(current_organization).index_by(&:id) if %w[constitution_mapper compliance_analyzer].include?(@ai_run.assistant_name)
    @document_types = settings_resolver.available_document_types if @ai_run.assistant_name == "document_summarizer"
  end

  def update
    updated_payload = accepted_payload

    ActiveRecord::Base.transaction do
      apply_result!(updated_payload)
      @ai_run.update!(
        accepted: true,
        accepted_at: Time.current,
        edited: updated_payload != @ai_run.output_payload,
        output_payload: updated_payload
      )
    end

    redirect_to after_accept_path, notice: acceptance_notice
  rescue ActiveRecord::RecordInvalid => error
    @context_record = find_context(@ai_run.context_type, @ai_run.context_id)
    @members = current_organization.members.active.alphabetically if @ai_run.assistant_name == "action_extractor"
    @members = current_organization.members.active.alphabetically if @ai_run.assistant_name == "governance_gap_analyzer"
    @members = current_organization.members.active.alphabetically if @ai_run.assistant_name == "meeting_reconstructor"
    @meeting_options = current_organization.meetings.reverse_chronologically if @ai_run.assistant_name == "meeting_reconstructor"
    @groups = settings_resolver.available_groups if @ai_run.assistant_name == "update_writer"
    @requirement_lookup = ComplianceRequirement.for_organization(current_organization).index_by(&:id) if %w[constitution_mapper compliance_analyzer].include?(@ai_run.assistant_name)
    @document_types = settings_resolver.available_document_types if @ai_run.assistant_name == "document_summarizer"
    flash.now[:alert] = error.record.errors.full_messages.to_sentence
    render :show, status: :unprocessable_entity
  end

  private
    def set_ai_run
      @ai_run = current_organization.ai_runs.find(params[:id])
    end

    def find_context(context_type, context_id)
      case context_type
      when "Meeting"
        current_organization.meetings.find(context_id)
      when "ConstitutionDocument"
        current_organization.constitution_documents.find(context_id)
      when "Organization"
        current_organization.tap { raise ActiveRecord::RecordNotFound unless current_organization.id == context_id.to_i }
      when "Document"
        current_organization.documents.find(context_id)
      when "InformationRequest"
        current_organization.information_requests.find(context_id)
      when "CaptureSession"
        current_organization.capture_sessions.find(context_id)
      else
        raise ActiveRecord::RecordNotFound
      end
    end

    def run_assistant(assistant_name, context)
      case assistant_name
      when "decision_extractor"
        Ai::DecisionExtractor.new(organization: current_organization, member: current_member).call(meeting: context, notes_text: params[:notes_text].to_s)
      when "action_extractor"
        Ai::ActionExtractor.new(organization: current_organization, member: current_member).call(meeting: context, notes_text: params[:notes_text].to_s)
      when "update_writer"
        Ai::UpdateWriter.new(organization: current_organization, member: current_member).call(
          prompt: params[:prompt].to_s,
          template_name: params[:template_name].to_s,
          audience_label: params[:audience_label].to_s,
          publication_label: settings_resolver.publication_label
        ).merge(
          "audience_kind" => params[:audience_kind].to_s,
          "group_id" => params[:group_id].presence
        )
      when "constitution_mapper"
        Ai::ConstitutionMapper.new(organization: current_organization, member: current_member).call(constitution_document: context)
      when "compliance_analyzer"
        Ai::ComplianceAnalyzer.new(organization: current_organization, member: current_member).call(organization: context)
      when "document_summarizer"
        Ai::DocumentSummarizer.new(organization: current_organization, member: current_member).call(document: context)
      when "governance_gap_analyzer"
        Ai::GovernanceGapAnalyzer.new(organization: current_organization, member: current_member).call(organization: context)
      when "meeting_reconstructor"
        Ai::MeetingReconstructor.new(organization: current_organization, member: current_member).call(capture_session: context)
      else
        raise Ai::UnavailableError, "That AI assistant is not available."
      end
    end

    def ensure_assistant_ready!(assistant_name)
      capability = assistant_capability(assistant_name)
      raise Ai::UnavailableError, "That AI assistant is not available." if capability.blank?

      if (reason = settings_resolver.ai_unavailable_reason(capability)).present?
        raise Ai::UnavailableError, reason
      end
    end

    def assistant_capability(assistant_name)
      case assistant_name
      when "decision_extractor", "action_extractor", "constitution_mapper", "compliance_analyzer", "governance_gap_analyzer", "meeting_reconstructor"
        "analysis"
      when "update_writer"
        "drafting"
      when "document_summarizer"
        "summaries"
      end
    end

    def input_payload_for(assistant_name)
      case assistant_name
      when "decision_extractor", "action_extractor"
        { "notes_text" => params[:notes_text].to_s }
      when "update_writer"
        {
          "prompt" => params[:prompt].to_s,
          "template_name" => params[:template_name].to_s,
          "audience_label" => params[:audience_label].to_s,
          "audience_kind" => params[:audience_kind].to_s,
          "group_id" => params[:group_id].presence
        }
      when "governance_gap_analyzer"
        { "gap_snapshot" => settings_resolver.governance_execution_gaps }
      when "meeting_reconstructor"
        capture_session = find_context(params[:context_type], params[:context_id])
        { "capture_text" => capture_session.combined_capture_text }
      else
        {}
      end
    end

    def accepted_payload
      raw = params.fetch(:ai_run, {}).permit!.to_h

      case @ai_run.assistant_name
      when "decision_extractor"
        { "decisions" => normalize_collection(raw["decisions"], %w[title summary]) }
      when "action_extractor"
        { "actions" => normalize_collection(raw["actions"], %w[title details owner_id due_on]) }
      when "update_writer"
        raw.fetch("update", {}).slice("title", "subject", "body", "audience_kind", "group_id")
      when "constitution_mapper"
        { "mappings" => normalize_collection(raw["mappings"], %w[requirement_id clause_number status rationale]) }
      when "compliance_analyzer"
        { "findings" => normalize_collection(raw["findings"], %w[requirement_id status summary recommendation]) }
      when "document_summarizer"
        {
          "summary" => raw["summary"].to_s,
          "key_points" => normalize_free_text_collection(raw["key_points"]),
          "document_type_id" => raw["document_type_id"].presence
        }
      when "governance_gap_analyzer"
        { "suggestions" => normalize_collection(raw["suggestions"], %w[kind title details due_on owner_id meeting_kind]) }
      when "meeting_reconstructor"
        {
          "meeting" => raw.fetch("meeting", {}).slice("title", "held_on", "location", "meeting_kind"),
          "minutes" => raw.fetch("minutes", {}).slice("title", "summary", "discussion_text", "decisions_text", "actions_text"),
          "decisions" => normalize_collection(raw["decisions"], %w[title summary]),
          "actions" => normalize_collection(raw["actions"], %w[title details owner_id due_on])
        }
      else
        @ai_run.output_payload
      end
    end

    def normalize_collection(values, allowed_keys)
      values.present? ? values.to_h.values.map { |entry| entry.slice(*allowed_keys) } : []
    end

    def normalize_free_text_collection(values)
      values.present? ? values.to_h.values.map { |entry| entry["text"].to_s.strip }.reject(&:blank?) : []
    end

    def apply_result!(payload)
      case @ai_run.assistant_name
      when "decision_extractor"
        meeting = find_context(@ai_run.context_type, @ai_run.context_id)
        payload.fetch("decisions", []).each do |decision|
          next if decision["title"].blank? || decision["summary"].blank?

          current_organization.decisions.create!(
            meeting:,
            creator: current_member,
            title: decision["title"],
            summary: decision["summary"],
            status: "draft",
            proposed_on: Date.current
          )
        end
      when "action_extractor"
        meeting = find_context(@ai_run.context_type, @ai_run.context_id)
        payload.fetch("actions", []).each do |action|
          next if action["title"].blank? || action["owner_id"].blank? || action["due_on"].blank?

          current_organization.action_items.create!(
            meeting:,
            owner_id: action["owner_id"],
            title: action["title"],
            details: action["details"],
            due_on: action["due_on"],
            status: "open"
          )
        end
      when "update_writer"
        update = current_organization.updates.new(
          title: payload["title"],
          subject: payload["subject"],
          body: payload["body"]
        )
        update.update_audiences.build(
          organization: current_organization,
          kind: payload["audience_kind"],
          group_id: payload["group_id"].presence
        )
        update.save!
        @created_update = update
      when "constitution_mapper"
        document = find_context(@ai_run.context_type, @ai_run.context_id)
        payload.fetch("mappings", []).each do |mapping|
          next if mapping["clause_number"].blank? || mapping["requirement_id"].blank?

          clause = document.constitution_clauses.find_by!(clause_number: mapping["clause_number"])
          clause_mapping = clause.clause_mappings.find_or_initialize_by(compliance_requirement_id: mapping["requirement_id"])
          clause_mapping.update!(
            status: mapping["status"],
            rationale: mapping["rationale"],
            ai_generated: true,
            reviewed_by: current_member,
            reviewed_at: Time.current
          )
        end
        ComplianceFinding.refresh_for!(current_organization)
      when "compliance_analyzer"
        payload.fetch("findings", []).each do |finding|
          record = current_organization.compliance_findings.find_by!(compliance_requirement_id: finding["requirement_id"])
          record.update!(
            status: finding["status"],
            summary: finding["summary"],
            recommendation: finding["recommendation"],
            reviewed_at: Time.current
          )
        end
      when "document_summarizer"
        document = find_context(@ai_run.context_type, @ai_run.context_id)
        document.update!(
          summary: payload["summary"],
          key_points_json: payload.fetch("key_points", []),
          document_type_id: payload["document_type_id"].presence || document.document_type_id
        )
      when "governance_gap_analyzer"
        payload.fetch("suggestions", []).each do |suggestion|
          next if suggestion["title"].blank? || suggestion["due_on"].blank?

          if suggestion["kind"] == "create_meeting"
            current_organization.meetings.create!(
              title: suggestion["title"],
              notes: suggestion["details"],
              held_on: suggestion["due_on"],
              status: "scheduled",
              meeting_kind: suggestion["meeting_kind"].presence || "committee"
            )
          else
            current_organization.action_items.create!(
              owner_id: suggestion["owner_id"].presence || current_member.id,
              title: suggestion["title"],
              details: suggestion["details"],
              due_on: suggestion["due_on"],
              status: "open"
            )
          end
        end
      when "meeting_reconstructor"
        capture_session = find_context(@ai_run.context_type, @ai_run.context_id)
        meeting_payload = payload.fetch("meeting", {})
        meeting = capture_session.meeting || current_organization.meetings.create!(
          title: meeting_payload["title"],
          held_on: meeting_payload["held_on"],
          location: meeting_payload["location"],
          status: "held",
          meeting_kind: meeting_payload["meeting_kind"],
          notes: payload.dig("minutes", "summary")
        )
        capture_session.update!(meeting:, ended_at: capture_session.ended_at || capture_session.started_at)

        minute_record = current_organization.minute_records.create!(
          meeting:,
          capture_session:,
          created_by: current_member,
          title: payload.dig("minutes", "title"),
          summary: payload.dig("minutes", "summary"),
          discussion_text: payload.dig("minutes", "discussion_text"),
          decisions_text: payload.dig("minutes", "decisions_text"),
          actions_text: payload.dig("minutes", "actions_text"),
          source_payload_json: payload
        )

        if minute_record.discussion_text.present?
          meeting.minute_entries.create!(
            organization: current_organization,
            content: minute_record.discussion_text,
            position: meeting.minute_entries.maximum(:position).to_i + 1,
            section_type: "discussion"
          )
        end

        payload.fetch("decisions", []).each do |decision_payload|
          next if decision_payload["title"].blank? || decision_payload["summary"].blank?

          decision = current_organization.decisions.create!(
            meeting:,
            group: meeting.group,
            creator: current_member,
            title: decision_payload["title"],
            summary: decision_payload["summary"],
            status: "draft",
            proposed_on: meeting.held_on
          )
          meeting.minute_entries.create!(
            organization: current_organization,
            decision:,
            content: decision.summary,
            position: meeting.minute_entries.maximum(:position).to_i + 1,
            section_type: "decision"
          )
        end

        payload.fetch("actions", []).each do |action_payload|
          next if action_payload["title"].blank? || action_payload["owner_id"].blank? || action_payload["due_on"].blank?

          action_item = current_organization.action_items.create!(
            meeting:,
            group: meeting.group,
            owner_id: action_payload["owner_id"],
            title: action_payload["title"],
            details: action_payload["details"],
            due_on: action_payload["due_on"],
            status: "open"
          )
          meeting.minute_entries.create!(
            organization: current_organization,
            action_item:,
            content: [ action_item.title, action_item.details ].compact.join(" — "),
            position: meeting.minute_entries.maximum(:position).to_i + 1,
            section_type: "action"
          )
          Notification.publish!(
            organization: current_organization,
            users: [ action_item.owner ],
            notification_type: "action_assigned",
            message: "A follow-up action from #{meeting.title} has been assigned to you.",
            source: action_item
          )
          CapturedActionReminderJob.set(wait_until: action_item.due_on.end_of_day).perform_later(current_organization.id, action_item.id)
        end
      end
    end

    def after_accept_path
      case @ai_run.assistant_name
      when "decision_extractor", "action_extractor"
        meeting_path(find_context(@ai_run.context_type, @ai_run.context_id))
      when "update_writer"
        edit_update_path(@created_update)
      when "constitution_mapper"
        constitution_document_path(find_context(@ai_run.context_type, @ai_run.context_id))
      when "compliance_analyzer"
        compliance_findings_path
      when "document_summarizer"
        document_path(find_context(@ai_run.context_type, @ai_run.context_id))
      when "governance_gap_analyzer"
        dashboard_path
      when "meeting_reconstructor"
        capture_session_path(find_context(@ai_run.context_type, @ai_run.context_id))
      else
        dashboard_path
      end
    end

    def acceptance_notice
      case @ai_run.assistant_name
      when "decision_extractor"
        "Draft decisions created from the AI review."
      when "action_extractor"
        "Action items created from the AI review."
      when "update_writer"
        "Draft update created from the AI review."
      when "constitution_mapper"
        "Clause mappings saved from the AI review."
      when "compliance_analyzer"
        "Compliance findings updated from the AI review."
      when "document_summarizer"
        "Document summary saved from the AI review."
      when "governance_gap_analyzer"
        "Governance follow-up created from the AI review."
      when "meeting_reconstructor"
        "Structured meeting records created from the AI review."
      else
        "AI review accepted."
      end
    end
end
