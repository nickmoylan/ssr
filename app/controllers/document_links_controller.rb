class DocumentLinksController < ApplicationController
  before_action :require_document_management!
  before_action :set_document_link, only: :destroy

  def create
    @document_link = current_organization.documents.find(document_link_params[:document_id]).document_links.new(
      linkable: linkable_record,
      relationship_type: document_link_params[:relationship_type]
    )

    if @document_link.save
      redirect_to linkable_record, notice: "Document linked."
    else
      redirect_to linkable_record, alert: @document_link.errors.full_messages.to_sentence
    end
  end

  def destroy
    linkable = @document_link.linkable
    @document_link.destroy!
    redirect_to linkable, notice: "Document link removed."
  end

  private
    def set_document_link
      @document_link = DocumentLink.joins(:document).where(documents: { organization_id: current_organization.id }).find(params[:id])
    end

    def document_link_params
      params.expect(document_link: [ :document_id, :linkable_type, :linkable_id, :relationship_type ])
    end

    def linkable_record
      @linkable_record ||= begin
        case document_link_params[:linkable_type]
        when "Meeting"
          current_organization.meetings.find(document_link_params[:linkable_id])
        when "Decision"
          current_organization.decisions.find(document_link_params[:linkable_id])
        when "ActionItem"
          current_organization.action_items.find(document_link_params[:linkable_id])
        when "ComplianceFinding"
          current_organization.compliance_findings.find(document_link_params[:linkable_id])
        when "OperationalEvent"
          current_organization.operational_events.find(document_link_params[:linkable_id])
        when "Member"
          current_organization.members.find(document_link_params[:linkable_id])
        when "Dispute"
          current_organization.disputes.find(document_link_params[:linkable_id])
        when "InterestDisclosure"
          current_organization.interest_disclosures.find(document_link_params[:linkable_id])
        when "RegulatoryFiling"
          current_organization.regulatory_filings.find(document_link_params[:linkable_id])
        when "FinancialStatementRecord"
          current_organization.financial_statement_records.find(document_link_params[:linkable_id])
        when "AnnualReturnRecord"
          current_organization.annual_return_records.find(document_link_params[:linkable_id])
        when "OfficerAppointment"
          current_organization.officer_appointments.find(document_link_params[:linkable_id])
        else
          raise ActiveRecord::RecordNotFound
        end
      end
    end
end
