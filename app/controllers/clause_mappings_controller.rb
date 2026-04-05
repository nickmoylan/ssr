class ClauseMappingsController < ApplicationController
  before_action :require_governance_management!
  before_action :set_clause_mapping, only: :update

  def create
    clause = current_organization.constitution_clauses.find(mapping_params[:constitution_clause_id])
    @clause_mapping = clause.clause_mappings.new(mapping_params.except(:constitution_clause_id))
    @clause_mapping.reviewed_by = current_member
    @clause_mapping.reviewed_at = Time.current
    @clause_mapping.ai_generated = false

    if @clause_mapping.save
      ComplianceFinding.refresh_for!(current_organization)
      redirect_to constitution_document_constitution_clause_path(clause.constitution_document, clause), notice: "Clause mapping saved."
    else
      redirect_to constitution_document_constitution_clause_path(clause.constitution_document, clause), alert: @clause_mapping.errors.full_messages.to_sentence
    end
  end

  def update
    if @clause_mapping.update(mapping_params.except(:constitution_clause_id).merge(reviewed_by: current_member, reviewed_at: Time.current, ai_generated: false))
      ComplianceFinding.refresh_for!(current_organization)
      redirect_to constitution_document_constitution_clause_path(@clause_mapping.constitution_clause.constitution_document, @clause_mapping.constitution_clause), notice: "Clause mapping updated."
    else
      redirect_to constitution_document_constitution_clause_path(@clause_mapping.constitution_clause.constitution_document, @clause_mapping.constitution_clause), alert: @clause_mapping.errors.full_messages.to_sentence
    end
  end

  private
    def set_clause_mapping
      @clause_mapping = ClauseMapping.joins(constitution_clause: { constitution_document: :organization }).where(constitution_documents: { organization_id: current_organization.id }).find(params[:id])
    end

    def mapping_params
      params.expect(clause_mapping: [ :constitution_clause_id, :compliance_requirement_id, :status, :rationale ])
    end
end
