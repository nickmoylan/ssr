module Settings
  class ComplianceController < BaseController
    def show
      @compliance_setting = settings_record(:compliance_setting)
      @frameworks = settings_resolver.enabled_compliance_frameworks.includes(:compliance_requirements)
      @active_constitution_document = current_organization.active_constitution_document
      @latest_constitution_document = current_organization.latest_constitution_document
      @pending_constitution_document = current_organization.pending_constitution_document
      @gap_count = current_organization.compliance_findings.where(status: "gap").count
      @governance_review_due = settings_resolver.governance_review_due?
      @governance_review_warning = settings_resolver.governance_review_warning?
      @governance_review_due_on = settings_resolver.governance_review_due_on
    end

    def update
      @compliance_setting = settings_record(:compliance_setting)

      if @compliance_setting.update(compliance_setting_params)
        redirect_to settings_compliance_path, notice: "Compliance defaults updated."
      else
        @frameworks = settings_resolver.enabled_compliance_frameworks.includes(:compliance_requirements)
        @active_constitution_document = current_organization.active_constitution_document
        @latest_constitution_document = current_organization.latest_constitution_document
        @pending_constitution_document = current_organization.pending_constitution_document
        @gap_count = current_organization.compliance_findings.where(status: "gap").count
        @governance_review_due = settings_resolver.governance_review_due?
        @governance_review_warning = settings_resolver.governance_review_warning?
        @governance_review_due_on = settings_resolver.governance_review_due_on
        render :show, status: :unprocessable_entity
      end
    end

    private
      def compliance_setting_params
        params.expect(
          compliance_setting: [
            :governance_review_cycle_months,
            :warning_threshold_days,
            :filing_warning_threshold_days,
            :default_reminder_window_days,
            :dispute_step_warning_days,
            :officer_compliance_warning_days,
            :committee_meeting_frequency_days,
            :committee_quorum_count,
            :general_meeting_quorum_count,
            :financial_membership_required_for_voting,
            :financial_membership_required_for_office,
            :incorporated_societies_pack_enabled,
            :charities_pack_enabled
          ]
        )
      end
  end
end
