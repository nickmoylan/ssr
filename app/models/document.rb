class Document < ApplicationRecord
  VISIBILITIES = %w[committee_only members public].freeze

  belongs_to :organization
  belongs_to :document_type
  belongs_to :document_category
  belongs_to :uploaded_by, class_name: "Member"
  belongs_to :current_version, class_name: "DocumentVersion", optional: true

  has_many :document_versions, dependent: :destroy
  has_many :document_links, dependent: :destroy
  has_many :linked_meetings, through: :document_links, source: :linkable, source_type: "Meeting"
  has_many :linked_decisions, through: :document_links, source: :linkable, source_type: "Decision"
  has_many :linked_action_items, through: :document_links, source: :linkable, source_type: "ActionItem"
  has_many :linked_compliance_findings, through: :document_links, source: :linkable, source_type: "ComplianceFinding"
  has_many :linked_operational_events, through: :document_links, source: :linkable, source_type: "OperationalEvent"
  has_many :linked_members, through: :document_links, source: :linkable, source_type: "Member"
  has_many :linked_disputes, through: :document_links, source: :linkable, source_type: "Dispute"
  has_many :linked_interest_disclosures, through: :document_links, source: :linkable, source_type: "InterestDisclosure"
  has_many :linked_regulatory_filings, through: :document_links, source: :linkable, source_type: "RegulatoryFiling"
  has_many :linked_financial_statement_records, through: :document_links, source: :linkable, source_type: "FinancialStatementRecord"
  has_many :linked_annual_return_records, through: :document_links, source: :linkable, source_type: "AnnualReturnRecord"
  has_many :linked_officer_appointments, through: :document_links, source: :linkable, source_type: "OfficerAppointment"
  has_many :source_conversions, class_name: "DocumentConversion", foreign_key: :source_document_id, dependent: :destroy
  has_many :output_conversions, class_name: "DocumentConversion", foreign_key: :output_document_id, dependent: :nullify

  validates :title, :visibility, presence: true
  validates :visibility, inclusion: { in: VISIBILITIES }
  validate :settings_records_belong_to_same_organization

  scope :latest, -> { order(updated_at: :desc, created_at: :desc) }
  scope :alphabetically, -> { order(:title, :created_at) }
  scope :preloaded, -> { includes(:document_type, :document_category, :uploaded_by, current_version: { file_attachment: :blob }) }
  scope :matching_title, ->(query) { where("documents.title ILIKE ?", "%#{sanitize_sql_like(query)}%") if query.present? }
  scope :for_type, ->(document_type_id) { where(document_type_id:) if document_type_id.present? }
  scope :for_category, ->(document_category_id) { where(document_category_id:) if document_category_id.present? }
  scope :with_visibility, ->(visibility) { where(visibility:) if visibility.present? }
  scope :linked_to_type, ->(linkable_type) do
    if linkable_type.present?
      joins(:document_links).where(document_links: { linkable_type: }).distinct
    end
  end
  scope :created_from, ->(from_date) { where("documents.created_at >= ?", from_date.beginning_of_day) if from_date.present? }
  scope :created_until, ->(to_date) { where("documents.created_at <= ?", to_date.end_of_day) if to_date.present? }

  def self.filtered(params)
    preloaded
      .matching_title(params[:query])
      .for_type(params[:document_type_id])
      .for_category(params[:document_category_id])
      .with_visibility(params[:visibility])
      .linked_to_type(params[:linkable_type])
      .created_from(params[:from])
      .created_until(params[:to])
      .latest
  end

  def add_version!(file:, uploaded_by:, notes: nil)
    transaction do
      version = document_versions.create!(
        uploaded_by:,
        uploaded_at: Time.current,
        version_number: next_version_number,
        notes:,
        file_format: DocumentVersion.detect_format(file),
        file:
      )
      version.refresh_extracted_text!
      update!(current_version: version)
      version
    end
  end

  def request_conversion!(target_format:, requested_by:)
    raise_invalid_conversion!("Upload a document version before running a conversion.") if current_version.blank?
    raise_invalid_conversion!("That conversion is not available for the current file.") unless available_target_formats.include?(target_format)
    raise_invalid_conversion!(conversion_unavailable_reason(target_format)) unless conversion_available?(target_format)

    conversion = source_conversions.create!(
      organization:,
      source_version: current_version,
      source_format: current_version.file_format,
      target_format:,
      requested_by:
    )

    DocumentConversionJob.perform_later(organization.id, conversion.id)
    conversion
  end

  def current_format
    current_version&.file_format
  end

  def suggested_summary?
    summary.present? || key_points_json.present?
  end

  def visible_to?(member)
    return false if member.blank? || member.organization_id != organization_id
    return true if visibility.in?(%w[members public])

    member.can_manage_governance? || member.can_manage_members?
  end

  def available_target_formats
    case current_format
    when "docx"
      [ "pdf" ]
    when "pdf"
      [ "docx" ]
    else
      []
    end
  end

  def conversion_available?(target_format)
    return false if current_format.blank?

    DocumentConversion.environment_ready_for?(source_format: current_format, target_format:)
  end

  def conversion_unavailable_reason(target_format)
    return "Upload a document version before running a conversion." if current_format.blank?

    DocumentConversion.environment_reason_for(source_format: current_format, target_format:)
  end

  private
    def raise_invalid_conversion!(message)
      conversion = source_conversions.build(
        organization:,
        source_version: current_version,
        source_format: current_version&.file_format || "pdf",
        target_format: "pdf",
        requested_by: uploaded_by,
        status: "pending"
      )
      conversion.errors.add(:base, message)
      raise ActiveRecord::RecordInvalid, conversion
    end

    def next_version_number
      document_versions.maximum(:version_number).to_i + 1
    end

    def settings_records_belong_to_same_organization
      errors.add(:document_type, I18n.t("errors.messages.same_organisation")) if document_type && document_type.organization_id != organization_id
      errors.add(:document_category, I18n.t("errors.messages.same_organisation")) if document_category && document_category.organization_id != organization_id
      errors.add(:uploaded_by, I18n.t("errors.messages.same_organisation")) if uploaded_by && uploaded_by.organization_id != organization_id
    end
end
