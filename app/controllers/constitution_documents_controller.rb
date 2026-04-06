class ConstitutionDocumentsController < ApplicationController
  before_action :require_governance_management!
  before_action :set_constitution_document, only: %i[show edit update extract_clauses refresh_findings]

  def create
    @constitution_document = current_organization.constitution_documents.new(constitution_document_params)

    if @constitution_document.save
      @constitution_document.extract_clauses!
      @governance_rule_set = GovernanceRuleSet.derive_for!(@constitution_document)
      ComplianceFinding.refresh_for!(current_organization)
      redirect_to governance_rule_set_path(@governance_rule_set), notice: "Constitution uploaded, clauses extracted, and rules proposed for review."
    else
      render_failure_for_invalid_create
    end
  rescue StandardError => error
    @constitution_document.errors.add(:base, error.message)
    render_failure_for_invalid_create
  end

  def show
    @clauses = @constitution_document.constitution_clauses.includes(:clause_mappings).ordered
    @requirements = settings_resolver.enabled_compliance_requirements
    @latest_ai_runs = current_organization.ai_runs.where(context_type: "ConstitutionDocument", context_id: @constitution_document.id).latest.limit(5)
    @governance_rule_sets = current_organization.governance_rule_sets.where(constitution_document: @constitution_document).latest.includes(:governance_rules)
  end

  def edit
  end

  def update
    if @constitution_document.update(constitution_document_params)
      if constitution_document_params[:document].present?
        @constitution_document.extract_clauses!
        GovernanceRuleSet.derive_for!(@constitution_document)
      end
      ComplianceFinding.refresh_for!(current_organization)
      redirect_to @constitution_document, notice: "Constitution updated."
    else
      render :edit, status: :unprocessable_entity
    end
  rescue StandardError => error
    @constitution_document.errors.add(:base, error.message)
    render :edit, status: :unprocessable_entity
  end

  def extract_clauses
    @constitution_document.extract_clauses!
    GovernanceRuleSet.derive_for!(@constitution_document)
    ComplianceFinding.refresh_for!(current_organization)
    redirect_to @constitution_document, notice: "Clauses extracted again and a fresh rule proposal was generated."
  end

  def refresh_findings
    ComplianceFinding.refresh_for!(current_organization)
    redirect_to compliance_findings_path, notice: "Compliance findings refreshed."
  end

  private
    def set_constitution_document
      @constitution_document = current_organization.constitution_documents.find(params[:id])
    end

    def constitution_document_params
      params.expect(constitution_document: [ :version_label, :effective_on, :document ])
    end

    def load_compliance_dashboard
      @constitution_documents = current_organization.constitution_documents.includes(:constitution_clauses).reverse_chronologically
      @active_constitution_document = current_organization.active_constitution_document
      @latest_constitution_document = current_organization.latest_constitution_document
      @pending_constitution_document = current_organization.pending_constitution_document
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

    def render_failure_for_invalid_create
      if params[:context] == "onboarding"
        @organization = current_organization
        @latest_constitution_document = current_organization.latest_constitution_document
        @pending_constitution_document = current_organization.pending_constitution_document
        @proposed_rule_set = current_organization.latest_proposed_governance_rule_set
        @active_rule_set = current_organization.active_governance_rule_set
        render "onboardings/show", status: :unprocessable_entity
      else
        load_compliance_dashboard
        render "compliance_findings/index", status: :unprocessable_entity
      end
    end
end
