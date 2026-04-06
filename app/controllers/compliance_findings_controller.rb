class ComplianceFindingsController < ApplicationController
  before_action :require_governance_management!
  before_action :set_finding, only: :show

  def index
    load_compliance_dashboard
  end

  def show
    @members = current_organization.members.active.alphabetically
  end

  def refresh
    ComplianceFinding.refresh_for!(current_organization)
    redirect_to compliance_findings_path, notice: "Compliance findings refreshed."
  rescue StandardError => error
    SystemError.capture!(
      error:,
      module_name: "compliance.findings",
      severity: "error",
      organization: current_organization
    )
    redirect_to compliance_findings_path, alert: "Compliance findings could not be refreshed."
  end

  private
    def set_finding
      @finding = current_organization.compliance_findings.includes(:compliance_requirement, :constitution_clause, compliance_action: :action_item, document_links: { document: [ :document_type, :document_category, current_version: { file_attachment: :blob } ] }).find(params[:id])
    end

    def load_compliance_dashboard
      @constitution_documents = current_organization.constitution_documents.includes(:constitution_clauses).reverse_chronologically
      @active_constitution_document = current_organization.active_constitution_document
      @latest_constitution_document = current_organization.latest_constitution_document
      @pending_constitution_document = current_organization.pending_constitution_document
      @constitution_document = current_organization.constitution_documents.new(
        effective_on: Date.current,
        version_label: "Version #{Date.current}"
      )
      @findings = current_organization.compliance_findings.includes(:compliance_requirement, :constitution_clause, compliance_action: :action_item).ordered
      @requirements = settings_resolver.enabled_compliance_requirements
      @frameworks = settings_resolver.enabled_compliance_frameworks.includes(:compliance_requirements)
      @latest_ai_runs = current_organization.ai_runs.where(assistant_name: %w[compliance_analyzer constitution_mapper]).latest.limit(5)
      @open_disputes = current_organization.disputes.open_cases.latest.limit(5)
      @active_interest_disclosures = current_organization.interest_disclosures.active.latest.limit(5)
      @due_regulatory_filings = settings_resolver.due_regulatory_filings.first(5)
      @officer_compliance_gaps = current_organization.officer_appointments.compliance_incomplete.includes(:member, :role_definition).limit(5)
      @missing_registered_office = settings_resolver.missing_registered_office?
      @missing_contact_people = settings_resolver.missing_contact_people?
    end
end
