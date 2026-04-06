class DocumentsController < ApplicationController
  before_action :set_document, only: %i[show edit update]
  before_action :require_document_management!, except: %i[index show]
  before_action :prepare_form_collections, only: %i[new create edit update]

  def index
    @documents = current_organization.documents.filtered(normalized_filter_params).select { |document| document.visible_to?(current_member) }
    @document_types = settings_resolver.available_document_types
    @document_categories = settings_resolver.available_document_categories
  end

  def show
    authorize_document_visibility!
    @versions = @document.document_versions.reverse_chronological.includes(file_attachment: :blob)
    @links = @document.document_links.latest.includes(:linkable)
    @conversions = @document.source_conversions.latest.includes(:requested_by, :output_document)
    @document_version = @document.document_versions.new
    @document_conversion = @document.source_conversions.new
    @link_targets = available_link_targets
  end

  def new
    @document = current_organization.documents.new(
      visibility: settings_resolver.default_document_visibility,
      document_type: settings_resolver.default_document_type,
      document_category: settings_resolver.default_document_category
    )
    @link_context = build_link_context
  end

  def create
    @document = current_organization.documents.new(document_params.merge(uploaded_by: current_member))

    Document.transaction do
      @document.save!
      @document.add_version!(file: version_params[:file], uploaded_by: current_member, notes: version_params[:notes])
      link_document_if_requested!(@document)
    end

    redirect_to after_create_path(@document), notice: create_notice
  rescue ActiveRecord::RecordInvalid => error
    merge_nested_record_errors_into(@document, error.record)
    @link_context = build_link_context
    render :new, status: :unprocessable_entity
  end

  def edit
    authorize_document_visibility!
    @link_context = build_link_context
  end

  def update
    authorize_document_visibility!

    if @document.update(document_params)
      redirect_to @document, notice: "Document details updated."
    else
      @link_context = build_link_context
      render :edit, status: :unprocessable_entity
    end
  end

  private
    def set_document
      @document = current_organization.documents.preloaded.find(params[:id])
    end

    def prepare_form_collections
      @document_types = settings_resolver.available_document_types
      @document_categories = settings_resolver.available_document_categories
    end

    def filter_params
      params.permit(:query, :document_type_id, :document_category_id, :visibility, :linkable_type, :from, :to)
    end

    def normalized_filter_params
      filter_params.to_h.symbolize_keys.merge(
        from: safe_date_param(filter_params[:from]),
        to: safe_date_param(filter_params[:to])
      )
    end

    def document_params
      params.expect(document: [ :title, :description, :document_type_id, :document_category_id, :visibility ])
    end

    def version_params
      params.expect(document_version: [ :file, :notes ])
    end

    def build_link_context
      return unless params[:linkable_type].present? && params[:linkable_id].present?

      linkable_for(params[:linkable_type], params[:linkable_id])
    rescue ActiveRecord::RecordNotFound
      nil
    end

    def link_document_if_requested!(document)
      return unless params[:linkable_type].present? && params[:linkable_id].present?

      document.document_links.create!(
        linkable: linkable_for(params[:linkable_type], params[:linkable_id]),
        relationship_type: params[:relationship_type].presence || "reference"
      )
    end

    def linkable_for(type, id)
      case type
      when "Meeting"
        current_organization.meetings.find(id)
      when "Decision"
        current_organization.decisions.find(id)
      when "ActionItem"
        current_organization.action_items.find(id)
      when "ComplianceFinding"
        current_organization.compliance_findings.find(id)
      when "OperationalEvent"
        current_organization.operational_events.find(id)
      when "Member"
        current_organization.members.find(id)
      when "Dispute"
        current_organization.disputes.find(id)
      when "InterestDisclosure"
        current_organization.interest_disclosures.find(id)
      when "RegulatoryFiling"
        current_organization.regulatory_filings.find(id)
      when "FinancialStatementRecord"
        current_organization.financial_statement_records.find(id)
      when "AnnualReturnRecord"
        current_organization.annual_return_records.find(id)
      when "OfficerAppointment"
        current_organization.officer_appointments.find(id)
      else
        raise ActiveRecord::RecordNotFound
      end
    end

    def available_link_targets
      {
        meetings: current_organization.meetings.reverse_chronologically.limit(10),
        decisions: current_organization.decisions.reverse_chronologically.limit(10),
        action_items: current_organization.action_items.alphabetically.limit(10),
        compliance_findings: current_organization.compliance_findings.ordered.limit(10),
        operational_events: current_organization.operational_events.reverse_chronological.limit(10),
        members: current_organization.members.active.alphabetically.limit(10),
        disputes: current_organization.disputes.latest.limit(10),
        interest_disclosures: current_organization.interest_disclosures.latest.limit(10),
        regulatory_filings: current_organization.regulatory_filings.reverse_chronologically.limit(10),
        officer_appointments: current_organization.officer_appointments.active.includes(:member, :role_definition).limit(10)
      }
    end

    def authorize_document_visibility!
      return if @document.visible_to?(current_member)

      redirect_to documents_path, alert: "You do not have permission to view that document."
    end

    def after_create_path(document)
      build_link_context || document
    end

    def create_notice
      build_link_context ? "Document uploaded and linked." : "Document uploaded."
    end

    def merge_nested_record_errors_into(record, failing_record)
      return if failing_record == record

      failing_record.errors.full_messages.each do |message|
        record.errors.add(:base, message)
      end
    end

    def safe_date_param(value)
      return if value.blank?

      value.to_date
    rescue Date::Error, ArgumentError
      nil
    end
end
