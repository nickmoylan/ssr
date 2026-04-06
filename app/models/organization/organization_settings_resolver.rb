class Organization < ApplicationRecord
  class OrganizationSettingsResolver
    MANAGEMENT_CANONICAL_KINDS = %w[
      chair
      deputy_chair
      secretary
      treasurer
      administrator
      operations_manager
    ].freeze
    AI_CAPABILITY_LABELS = {
      "drafting" => "drafting help",
      "summaries" => "summaries",
      "analysis" => "analysis support"
    }.freeze

    def initialize(organization)
      @organization = organization
    end

    attr_reader :organization

    def communication_setting
      organization.communication_setting || organization.build_communication_setting
    end

    def email_setting
      organization.email_setting || organization.build_email_setting
    end

    def branding_setting
      organization.branding_setting || organization.build_branding_setting
    end

    def integration_setting
      organization.integration_setting || organization.build_integration_setting
    end

    def ai_setting
      organization.ai_setting || organization.build_ai_setting
    end

    def compliance_setting
      organization.compliance_setting || organization.build_compliance_setting
    end

    def document_setting
      organization.document_setting || organization.build_document_setting
    end

    def organization_display_name
      branding_setting&.display_label.presence || organization.name
    end

    def short_label
      branding_setting&.short_label.presence || organization_display_name
    end

    def publication_label
      branding_setting.publication_label.presence || organization_display_name
    end

    def sender_name
      communication_setting&.default_sender_name.presence || organization_display_name
    end

    def sender_email
      communication_setting&.default_sender_email.presence || organization.primary_contact_email
    end

    def reply_to_email
      communication_setting&.default_reply_to_email.presence || sender_email
    end

    def from_address
      return if sender_email.blank?

      sender_name.present? ? "#{sender_name} <#{sender_email}>" : sender_email
    end

    def email_ready?
      ApplicationMailer.delivery_environment_configured? && sender_email.present?
    end

    def default_meeting_provider
      integration_setting.default_meeting_provider
    end

    def meeting_provider_enabled?(provider)
      case provider.to_s
      when "zoom"
        integration_setting.zoom_launch_enabled?
      when "teams"
        integration_setting.teams_launch_enabled?
      else
        false
      end
    end

    def provider_status(provider)
      case provider.to_s
      when "xero"
        if Xero::Configuration.new.ready? == false
          "not_configured"
        elsif organization.xero_connections.active.latest.any?(&:connected?)
          "connected"
        else
          "disconnected"
        end
      when "zoom"
        if ENV["ZOOM_CLIENT_ID"].blank? || ENV["ZOOM_CLIENT_SECRET"].blank?
          "not_configured"
        elsif integration_setting.zoom_status == "connected" && integration_setting.zoom_connected_at.present?
          "connected"
        else
          "disconnected"
        end
      when "teams"
        if ENV["MICROSOFT_CLIENT_ID"].blank? || ENV["MICROSOFT_CLIENT_SECRET"].blank? || ENV["MICROSOFT_TENANT_ID"].blank?
          "not_configured"
        elsif integration_setting.teams_status == "connected" && integration_setting.teams_connected_at.present?
          "connected"
        else
          "disconnected"
        end
      else
        "not_configured"
      end
    end

    def update_warning_threshold_days
      communication_setting.update_warning_threshold_days
    end

    def enabled_compliance_frameworks
      ComplianceFramework.enabled_for(organization)
    end

    def enabled_compliance_requirements
      ComplianceRequirement.for_organization(organization)
    end

    def active_governance_rule_set
      organization.active_governance_rule_set
    end

    def meeting_type_options
      return active_governance_rule_set.meeting_kind_options if active_governance_rule_set.present?

      GovernanceRuleSet::SUPPORTED_MEETING_KINDS.map { |meeting_kind| [ meeting_kind.humanize, meeting_kind ] }
    end

    def meeting_type_labels
      meeting_type_options.to_h.invert
    end

    def compliance_warning_threshold_days
      compliance_setting.warning_threshold_days
    end

    def filing_warning_threshold_days
      compliance_setting.filing_warning_threshold_days
    end

    def committee_meeting_frequency_days
      return active_governance_rule_set.meeting_frequency_for("committee") if active_governance_rule_set.present?

      compliance_setting.committee_meeting_frequency_days
    end

    def committee_quorum_count
      return active_governance_rule_set.quorum_for("committee") if active_governance_rule_set.present?

      compliance_setting.committee_quorum_count
    end

    def general_meeting_quorum_count
      return active_governance_rule_set.quorum_for("general") || active_governance_rule_set.quorum_for("agm") if active_governance_rule_set.present?

      compliance_setting.general_meeting_quorum_count
    end

    def financial_membership_required_for_voting?
      return active_governance_rule_set.membership_rule_value("voting_financial_required")[:financial_required] if active_governance_rule_set.present?

      compliance_setting.financial_membership_required_for_voting?
    end

    def financial_membership_required_for_office?
      return active_governance_rule_set.membership_rule_value("office_financial_required")[:financial_required] if active_governance_rule_set.present?

      compliance_setting.financial_membership_required_for_office?
    end

    def default_reminder_window_days
      compliance_setting.default_reminder_window_days
    end

    def dispute_step_warning_days
      compliance_setting.dispute_step_warning_days
    end

    def officer_compliance_warning_days
      compliance_setting.officer_compliance_warning_days
    end

    def governance_review_due?
      return true if governance_review_due_on.blank?

      governance_review_due_on < Date.current
    end

    def governance_review_warning?
      return false if governance_review_due?
      return false if governance_review_due_on.blank?

      governance_review_due_on <= Date.current + compliance_warning_threshold_days.days
    end

    def governance_review_due_on
      return if latest_governance_meeting_on.blank?

      latest_governance_meeting_on + compliance_setting.governance_review_cycle_months.months
    end

    def latest_governance_meeting_on
      organization.meetings.where(status: "held").maximum(:held_on)
    end

    def latest_committee_meeting_on
      organization.meetings.where(meeting_kind: "committee", status: "held").maximum(:held_on)
    end

    def committee_meeting_due_on
      latest_committee_meeting_on&.+(committee_meeting_frequency_days.days)
    end

    def committee_meeting_warning?
      return false if committee_meeting_overdue?
      return false if committee_meeting_due_on.blank?

      committee_meeting_due_on <= Date.current + compliance_warning_threshold_days.days
    end

    def committee_meeting_overdue?
      committee_meeting_due_on.present? && committee_meeting_due_on < Date.current
    end

    def unfinancial_member_count
      organization.unfinancial_members.count
    end

    def unfinancial_members
      organization.unfinancial_members.alphabetically.limit(10)
    end

    def agm_meetings_missing_requirements
      organization.meetings.includes(:agm_checklist).select(&:agm?).select { |meeting| meeting.missing_agm_items.any? }
    end

    def governance_execution_gaps
      [].tap do |gaps|
        agm_meetings_missing_requirements.each do |meeting|
          gaps << {
            kind: "agm_checklist",
            title: "Complete AGM requirements for #{meeting.title}",
            details: meeting.missing_meeting_requirements.to_sentence,
            source: meeting
          }
        end

        if committee_meeting_overdue?
          gaps << {
            kind: "meeting_frequency",
            title: "Schedule the next committee meeting",
            details: "No committee meeting has been recorded inside the #{committee_meeting_frequency_days}-day window.",
            source: organization
          }
        end

        due_regulatory_filings.each do |filing|
          gaps << {
            kind: "filing",
            title: "Update #{filing.filing_type.humanize} filing",
            details: "#{filing.filing_type.humanize} is #{filing.due_state.humanize.downcase}.",
            source: filing
          }
        end

        if active_interest_disclosure_count.zero?
          gaps << {
            kind: "disclosures",
            title: "Review whether current conflicts need to be disclosed",
            details: "No active disclosures are currently recorded in the interests register.",
            source: organization
          }
        end

        organization.meetings.reverse_chronologically.limit(5).each do |meeting|
          next if meeting.document_pack.any?

          gaps << {
            kind: "documents",
            title: "Attach documents to #{meeting.title}",
            details: "This meeting does not have a briefing pack or minutes attached yet.",
            source: meeting
          }
        end

        organization.capture_sessions.includes(:meeting_transcripts, :minute_records).latest.each do |capture_session|
          if capture_session.latest_transcript&.completed? && capture_session.minute_records.empty?
            gaps << {
              kind: "capture_review",
              title: "Review captured meeting notes for #{capture_session.title_for_display}",
              details: "Transcript is ready, but the structured meeting record has not been confirmed yet.",
              source: capture_session
            }
          end
        end

        organization.minute_records.pending_approval.includes(:meeting).each do |minute_record|
          gaps << {
            kind: "minutes_approval",
            title: "Approve #{minute_record.title}",
            details: "This minute record has been circulated and still needs formal approval at a later meeting.",
            source: minute_record
          }
        end
      end
    end

    def requirements_for(meeting_kind)
      active_governance_rule_set&.requirements_for(meeting_kind) || []
    end

    def quorum_for(meeting_kind)
      return active_governance_rule_set.quorum_for(meeting_kind) || active_governance_rule_set.quorum_for("general") if active_governance_rule_set.present? && meeting_kind == "special_general"
      return active_governance_rule_set.quorum_for(meeting_kind) if active_governance_rule_set.present?

      if %w[agm general special_general].include?(meeting_kind)
        general_meeting_quorum_count
      else
        committee_quorum_count
      end
    end

    def proxy_allowed_for?(meeting_kind)
      return active_governance_rule_set.proxy_allowed_for?(meeting_kind) if active_governance_rule_set.present?
      return true if %w[agm general special_general].include?(meeting_kind)

      false
    end

    def ai_provider_configured?
      ai_api_key.present?
    end

    def ai_provider_source
      return "settings" if ai_setting.provider_api_key_configured?
      return "environment" if ENV["OPENAI_API_KEY"].present?

      nil
    end

    def ai_provider_name
      ai_setting.provider_name.presence || "openai"
    end

    def ai_model_name
      ai_setting.provider_model.presence || ENV.fetch("OPENAI_MODEL", "gpt-4o-mini")
    end

    def ai_api_key
      ai_setting.provider_api_key.presence || ENV["OPENAI_API_KEY"]
    end

    def ai_enabled_for?(capability)
      return false unless ai_setting.enabled?

      case capability.to_s
      when "drafting"
        ai_setting.drafting_enabled?
      when "summaries"
        ai_setting.summaries_enabled?
      when "analysis"
        ai_setting.analysis_enabled?
      else
        false
      end
    end

    def ai_ready_for?(capability)
      ai_setting.enabled? && ai_enabled_for?(capability) && ai_provider_configured?
    end

    def transcription_ready?
      ai_provider_configured?
    end

    def transcription_status_label
      return "Ready" if transcription_ready?

      "Not configured"
    end

    def transcription_unavailable_reason
      return "Add a real provider key in Settings before running transcription." unless transcription_ready?

      nil
    end

    def ai_unavailable_reason(capability)
      return "Turn on AI in Settings before using this AI assist feature." unless ai_setting.enabled?
      return "Turn on #{ai_capability_label(capability)} in Settings before using this AI assist feature." unless ai_enabled_for?(capability)
      return "Add a real provider key in Settings before using this AI assist feature." unless ai_provider_configured?

      nil
    end

    def document_ai_ready?
      ai_ready_for?("summaries")
    end

    def document_ai_status_label
      return "Ready" if document_ai_ready?
      return "AI off" unless ai_setting.enabled?
      return "Summaries off" unless ai_enabled_for?("summaries")

      "Not configured"
    end

    def document_ai_unavailable_reason
      return "Turn on AI in Settings before using document summaries." unless ai_setting.enabled?
      return "Turn on summaries in Settings before using document summaries." unless ai_enabled_for?("summaries")
      return "Add a real provider key in Settings before using document summaries." unless ai_provider_configured?

      nil
    end

    def required_governance_role_definitions
      grouped = active_officer_roles
        .where.not(canonical_kind: nil)
        .order(:sort_order, :name)
        .group_by(&:canonical_kind)

      grouped.values.map(&:first)
    end

    def missing_governance_role_definitions
      active_appointments = organization.officer_appointments
        .active
        .joins(:role_definition)
        .pluck("role_definitions.canonical_kind")
        .compact
        .uniq

      required_governance_role_definitions.reject do |role_definition|
        active_appointments.include?(role_definition.canonical_kind)
      end
    end

    def missing_registered_office?
      organization.current_registered_office_record.blank?
    end

    def missing_contact_people?
      organization.current_contact_person_records.none?
    end

    def due_regulatory_filings
      organization.regulatory_filings.select(&:attention_required?)
    end

    def active_interest_disclosure_count
      organization.interest_disclosures.active.count
    end

    def open_dispute_count
      organization.disputes.open_cases.count
    end

    def officer_compliance_gap_count
      organization.officer_appointments.compliance_incomplete.count
    end

    def management_canonical_kinds
      active_role_definitions.where(canonical_kind: MANAGEMENT_CANONICAL_KINDS).pluck(:canonical_kind).uniq
    end

    def available_membership_classes
      organization.membership_classes.active.ordered
    end

    def available_groups
      organization.groups.active.ordered
    end

    def governance_groups
      organization.groups.active.ordered
    end

    def available_operational_role_definitions
      organization.operational_role_definitions.active.ordered
    end

    def available_document_types
      organization.document_types.active.ordered
    end

    def available_document_categories
      organization.document_categories.active.ordered
    end

    def default_document_visibility
      document_setting.default_visibility
    end

    def default_document_type
      available_document_types.find(&:system_default?) || available_document_types.first
    end

    def default_document_category
      available_document_categories.find { |category| category.code == "general" } || available_document_categories.first
    end

    def assignment_roles
      organization.role_definitions.active.assignment_roles.ordered
    end

    def officer_roles
      active_officer_roles.ordered
    end

    private
      def active_role_definitions
        organization.role_definitions.active
      end

      def active_officer_roles
        active_role_definitions.officer_roles
      end

      def ai_capability_label(capability)
        AI_CAPABILITY_LABELS.fetch(capability.to_s, capability.to_s.humanize.downcase)
      end
  end
end
