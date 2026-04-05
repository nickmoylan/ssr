class ComplianceFinding < ApplicationRecord
  class Generator
    def initialize(organization)
      @organization = organization
    end

    def refresh!
      ComplianceRequirement.for_organization(organization).each do |requirement|
        finding = organization.compliance_findings.find_or_initialize_by(compliance_requirement: requirement)
        finding.assign_attributes(attributes_for(requirement))
        finding.save!
      end

      organization.compliance_findings.where.not(compliance_requirement: ComplianceRequirement.for_organization(organization)).destroy_all
    end

    private
      attr_reader :organization

      def attributes_for(requirement)
        case requirement.metadata_json["match_strategy"].presence || default_match_strategy_for(requirement)
        when "active_appointment"
          role_finding_attributes(requirement)
        when "recent_record"
          meeting_record_attributes(requirement)
        when "current_registered_office"
          registered_office_attributes(requirement)
        when "current_contact_person"
          contact_person_attributes(requirement)
        when "regulatory_filing"
          regulatory_filing_attributes(requirement)
        when "financial_statements"
          financial_statement_attributes(requirement)
        when "officer_consent"
          officer_consent_attributes(requirement)
        when "officer_qualification"
          officer_qualification_attributes(requirement)
        else
          clause_mapping_attributes(requirement)
        end
      end

      def clause_mapping_attributes(requirement)
        mapping = current_mapping_for(requirement)

        if mapping
          {
            constitution_clause: mapping.constitution_clause,
            status: mapping.status,
            summary: summary_for_mapping(requirement, mapping),
            evidence: evidence_for_clause(mapping.constitution_clause),
            recommendation: recommendation_for(requirement, mapping.status)
          }
        else
          {
            constitution_clause: nil,
            status: "gap",
            summary: "No constitution clause has been mapped to this requirement yet.",
            evidence: "No mapped clause recorded.",
            recommendation: recommendation_for(requirement, "gap")
          }
        end
      end

      def role_finding_attributes(requirement)
        canonical_kind = requirement.metadata_json["canonical_kind"]
        role_definition = organization.role_definitions.active.find_by(canonical_kind:)
        appointment = organization.officer_appointments.active.joins(:role_definition).find_by(role_definitions: { canonical_kind: canonical_kind })

        if role_definition && appointment
          {
            source: appointment,
            status: "aligned",
            summary: "#{role_definition.name} is currently appointed.",
            evidence: "Officer appointment held by #{appointment.member.name}.",
            recommendation: "Keep the appointment record current."
          }
        else
          {
            source: role_definition,
            status: "gap",
            summary: "#{requirement.title} is not currently covered by an active appointment.",
            evidence: role_definition ? "Role definition exists but no active appointment is recorded." : "No active role definition with the expected canonical meaning is available.",
            recommendation: "Appoint the role and keep the officer record current."
          }
        end
      end

      def meeting_record_attributes(requirement)
        latest_record = latest_meeting_for(requirement)
        return missing_meeting_record_attributes(requirement) unless latest_record

        due_on = latest_record.held_on + review_cycle_for(requirement)

        if due_on < Date.current
          overdue_meeting_record_attributes(requirement, latest_record, due_on)
        elsif due_on <= Date.current + warning_window_for(requirement)
          warning_meeting_record_attributes(requirement, latest_record, due_on)
        else
          aligned_meeting_record_attributes(latest_record, due_on)
        end
      end

      def current_mapping_for(requirement)
        ClauseMapping
          .joins(constitution_clause: :constitution_document)
          .where(compliance_requirement: requirement, constitution_documents: { organization_id: organization.id })
          .order(reviewed_at: :desc, updated_at: :desc)
          .first
      end

      def summary_for_mapping(requirement, mapping)
        case mapping.status
        when "aligned"
          "#{requirement.title} is clearly covered by clause #{mapping.constitution_clause.clause_number}."
        when "partial"
          "#{requirement.title} is only partly covered by clause #{mapping.constitution_clause.clause_number}."
        when "unclear"
          "#{requirement.title} still needs human review against clause #{mapping.constitution_clause.clause_number}."
        else
          "#{requirement.title} is not adequately covered by clause #{mapping.constitution_clause.clause_number}."
        end
      end

      def evidence_for_clause(clause)
        [
          ("Clause #{clause.clause_number}" if clause.clause_number.present?),
          clause.heading.presence
        ].compact.join(" · ").presence || clause.body.truncate(140)
      end

      def recommendation_for(requirement, status)
        case status
        when "aligned"
          "Keep the mapped evidence current and review it during the next governance cycle."
        when "partial"
          "Clarify the constitution wording or document the missing operational step for #{requirement.title.downcase}."
        when "unclear"
          "Review the clause wording and decide whether a clearer mapping or governance change is needed."
        else
          "Create a governance action to close the gap for #{requirement.title.downcase}."
        end
      end

      def default_match_strategy_for(requirement)
        case requirement.evidence_type
        when "governance_role"
          "active_appointment"
        when "meeting_record"
          "recent_record"
        when "system_record"
          "system_record"
        else
          "clause_mapping"
        end
      end

      def registered_office_attributes(requirement)
        record = organization.current_registered_office_record

        if record
          {
            source: record,
            status: "aligned",
            summary: "#{requirement.title} is covered by a current record.",
            evidence: "Current registered office effective from #{I18n.l(record.effective_on, format: :long)}.",
            recommendation: "Keep the registered office history current whenever the official address changes."
          }
        else
          {
            source: nil,
            status: "gap",
            summary: "#{requirement.title} is missing.",
            evidence: "No current registered office record is stored.",
            recommendation: "Record the current registered office and keep the address history up to date."
          }
        end
      end

      def contact_person_attributes(requirement)
        record = organization.current_contact_person

        if record
          {
            source: record,
            status: "aligned",
            summary: "#{requirement.title} is covered by a current contact person.",
            evidence: "#{record.full_name} is the current contact person from #{I18n.l(record.effective_on, format: :long)}.",
            recommendation: "Keep the contact person details current whenever responsibilities change."
          }
        else
          {
            source: nil,
            status: "gap",
            summary: "#{requirement.title} is missing.",
            evidence: "No current contact person is recorded.",
            recommendation: "Record at least one current contact person with reliable contact details."
          }
        end
      end

      def regulatory_filing_attributes(requirement)
        filing = organization.regulatory_filings.where(filing_type: requirement.metadata_json["filing_type"]).order(period_end: :desc, due_on: :desc).first
        return missing_regulatory_filing_attributes(requirement) unless filing

        case filing.due_state
        when "accepted", "submitted", "upcoming"
          {
            source: filing,
            status: "aligned",
            summary: "#{requirement.title} is being tracked.",
            evidence: "Current filing is due on #{I18n.l(filing.due_on, format: :long)} and is currently #{filing.due_state.humanize.downcase}.",
            recommendation: "Keep the filing record current through submission and acceptance."
          }
        when "in_progress", "due"
          {
            source: filing,
            status: "partial",
            summary: "#{requirement.title} needs attention soon.",
            evidence: "Current filing is due on #{I18n.l(filing.due_on, format: :long)} and is currently #{filing.due_state.humanize.downcase}.",
            recommendation: "Finish and submit the filing before the due date passes."
          }
        else
          {
            source: filing,
            status: "gap",
            summary: "#{requirement.title} is overdue or needs attention.",
            evidence: "Current filing was due on #{I18n.l(filing.due_on, format: :long)} and is currently #{filing.due_state.humanize.downcase}.",
            recommendation: "Update the filing immediately and record the submission state."
          }
        end
      end

      def financial_statement_attributes(requirement)
        record = organization.financial_statement_records.order(period_end: :desc, created_at: :desc).first
        return missing_financial_statement_attributes(requirement) unless record

        case record.due_state
        when "accepted", "submitted", "upcoming"
          {
            source: record,
            status: "aligned",
            summary: "#{requirement.title} is being tracked.",
            evidence: "Latest financial statement record covers #{I18n.l(record.period_start, format: :long)} to #{I18n.l(record.period_end, format: :long)} and is currently #{record.due_state.humanize.downcase}.",
            recommendation: "Keep the preparation and review dates current and attach the final document."
          }
        when "in_progress", "due"
          {
            source: record,
            status: "partial",
            summary: "#{requirement.title} needs attention soon.",
            evidence: "Latest financial statement record is currently #{record.due_state.humanize.downcase}.",
            recommendation: "Complete the statement review and attach the final document before the filing deadline."
          }
        else
          {
            source: record,
            status: "gap",
            summary: "#{requirement.title} needs attention.",
            evidence: "Latest financial statement record is currently #{record.due_state.humanize.downcase}.",
            recommendation: "Bring the financial statement record up to date and attach the supporting document."
          }
        end
      end

      def officer_consent_attributes(requirement)
        missing_appointments = organization.officer_appointments.active.includes(:member, :role_definition).select { |appointment| appointment.consent_on.blank? }

        if missing_appointments.empty?
          {
            source: organization.officer_appointments.active.first,
            status: "aligned",
            summary: "#{requirement.title} is covered.",
            evidence: "Every active officer appointment has a recorded consent date.",
            recommendation: "Keep officer consent records current whenever appointments change."
          }
        else
          {
            source: missing_appointments.first,
            status: "gap",
            summary: "#{requirement.title} is incomplete.",
            evidence: "#{missing_appointments.first.role_definition.name} for #{missing_appointments.first.member.name} is missing consent. #{missing_appointments.size > 1 ? "#{missing_appointments.size} appointments are incomplete." : ""}".strip,
            recommendation: "Record consent for every active officer appointment."
          }
        end
      end

      def officer_qualification_attributes(requirement)
        missing_appointments = organization.officer_appointments.active.includes(:member, :role_definition).reject(&:qualification_recorded?)

        if missing_appointments.empty?
          {
            source: organization.officer_appointments.active.first,
            status: "aligned",
            summary: "#{requirement.title} is covered.",
            evidence: "Every active officer appointment has a recorded qualification check.",
            recommendation: "Repeat qualification and disqualification checks whenever appointments are renewed."
          }
        else
          {
            source: missing_appointments.first,
            status: "gap",
            summary: "#{requirement.title} is incomplete.",
            evidence: "#{missing_appointments.first.role_definition.name} for #{missing_appointments.first.member.name} still has compliance gaps. #{missing_appointments.size > 1 ? "#{missing_appointments.size} appointments are incomplete." : ""}".strip,
            recommendation: "Record qualification certification and disqualification checks for every active officer."
          }
        end
      end

      def latest_meeting_for(requirement)
        statuses = requirement.metadata_json["meeting_statuses"].presence || %w[scheduled held archived]
        organization.meetings.where(status: statuses).order(held_on: :desc).first
      end

      def review_cycle_for(requirement)
        setting_name = requirement.metadata_json["cycle_setting"].presence || "governance_review_cycle_months"
        months = organization.settings_resolver.compliance_setting.public_send(setting_name)
        months.months
      end

      def warning_window_for(requirement)
        setting_name = requirement.metadata_json["warning_setting"].presence || "warning_threshold_days"
        days = organization.settings_resolver.compliance_setting.public_send(setting_name)
        days.days
      end

      def missing_meeting_record_attributes(requirement)
        {
          source: nil,
          status: "gap",
          summary: "No governance meeting is recorded within the current review cycle.",
          evidence: "No governance meetings have been recorded.",
          recommendation: "Schedule a governance review meeting and record it in the system before the next review threshold is reached."
        }
      end

      def missing_regulatory_filing_attributes(requirement)
        {
          source: nil,
          status: "gap",
          summary: "No filing record has been created for this obligation yet.",
          evidence: "No current #{requirement.title.downcase} record exists.",
          recommendation: "Create a filing record with its period and due date so the obligation can be tracked."
        }
      end

      def missing_financial_statement_attributes(requirement)
        {
          source: nil,
          status: "gap",
          summary: "No financial statement record has been created yet.",
          evidence: "No financial statement preparation or review record is stored.",
          recommendation: "Create a financial statement record and attach the working papers or final document."
        }
      end

      def overdue_meeting_record_attributes(requirement, latest_record, due_on)
        {
          source: latest_record,
          status: "gap",
          summary: "#{requirement.title} is overdue based on the current review cycle.",
          evidence: "Latest meeting held on #{I18n.l(latest_record.held_on, format: :long)}. Review was due by #{I18n.l(due_on, format: :long)}.",
          recommendation: "Schedule the next governance review meeting now and record it in the system."
        }
      end

      def warning_meeting_record_attributes(requirement, latest_record, due_on)
        {
          source: latest_record,
          status: "partial",
          summary: "#{requirement.title} will need attention soon.",
          evidence: "Latest meeting held on #{I18n.l(latest_record.held_on, format: :long)}. The next review is due by #{I18n.l(due_on, format: :long)}.",
          recommendation: "Schedule the next governance review meeting before the warning window closes."
        }
      end

      def aligned_meeting_record_attributes(latest_record, due_on)
        {
          source: latest_record,
          status: "aligned",
          summary: "A governance meeting has been recorded within the current review cycle.",
          evidence: "Latest meeting held on #{I18n.l(latest_record.held_on, format: :long)}. The next review is due by #{I18n.l(due_on, format: :long)}.",
          recommendation: "Keep meeting records up to date."
        }
      end
  end
end
