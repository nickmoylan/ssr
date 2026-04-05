class ConstitutionClausesController < ApplicationController
  before_action :require_governance_management!
  before_action :set_constitution_document
  before_action :set_clause

  def show
    @mappings = @clause.clause_mappings.includes(:compliance_requirement, :reviewed_by).latest
    @available_requirements = settings_resolver.enabled_compliance_requirements
    @new_mapping = @clause.clause_mappings.new(status: "unclear")
  end

  private
    def set_constitution_document
      @constitution_document = current_organization.constitution_documents.find(params[:constitution_document_id])
    end

    def set_clause
      @clause = @constitution_document.constitution_clauses.find(params[:id])
    end
end
