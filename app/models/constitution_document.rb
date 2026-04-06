class ConstitutionDocument < ApplicationRecord
  EXTRACTION_STATUSES = %w[pending complete failed].freeze
  SUPPORTED_CONTENT_TYPES = [
    "text/plain",
    "text/markdown",
    "application/pdf",
    "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
  ].freeze

  belongs_to :organization

  has_many :constitution_clauses, dependent: :destroy
  has_one_attached :document

  validates :version_label, :effective_on, :extraction_status, presence: true
  validates :extraction_status, inclusion: { in: EXTRACTION_STATUSES }
  validate :document_presence
  validate :supported_document_type

  scope :reverse_chronologically, -> { order(effective_on: :desc, created_at: :desc) }

  def extract_clauses!(requested_by: Current.member)
    extracted_clauses = ConstitutionDocument::ClauseExtractor.new(
      ConstitutionDocument::TextExtractor.new(self).extract_pages
    ).extract

    transaction do
      GovernanceRule
        .joins(:governance_rule_set)
        .where(governance_rule_sets: { constitution_document_id: id })
        .where.not(source_clause_id: nil)
        .update_all(source_clause_id: nil, updated_at: Time.current)

      constitution_clauses.destroy_all
      extracted_clauses.each.with_index(1) do |attributes, index|
        constitution_clauses.create!(attributes.merge(position: index))
      end

      update!(
        extraction_status: "complete",
        extracted_at: Time.current,
        extraction_error_message: nil
      )
    end
  rescue StandardError => error
    update_columns(
      extraction_status: "failed",
      extraction_error_message: error.message.to_s.truncate(500),
      updated_at: Time.current
    )
    SystemError.capture!(
      error:,
      module_name: "compliance.constitution_document",
      severity: "error",
      organization:,
      source: self,
      context: { requested_by_id: requested_by&.id, constitution_document_id: id }
    )
    raise
  end

  def extracted?
    extraction_status == "complete"
  end

  def filename
    document.filename.to_s if document.attached?
  end

  private
    def document_presence
      errors.add(:document, "must be attached") unless document.attached?
    end

    def supported_document_type
      return unless document.attached?

      content_type = document.blob.content_type.presence || Marcel::MimeType.for(document.blob.filename.to_s)
      return if SUPPORTED_CONTENT_TYPES.include?(content_type)

      errors.add(:document, "must be a PDF, DOCX, TXT, or Markdown file")
    end
end
