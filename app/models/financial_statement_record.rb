class FinancialStatementRecord < ApplicationRecord
  STATUSES = %w[upcoming due overdue in_progress submitted accepted needs_attention].freeze

  belongs_to :organization
  belongs_to :regulatory_filing, optional: true
  belongs_to :attached_document, class_name: "Document", optional: true

  has_many :document_links, as: :linkable, dependent: :destroy
  has_many :documents, through: :document_links

  validates :period_start, :period_end, :status, presence: true
  validates :status, inclusion: { in: STATUSES }
  validate :same_organization

  before_validation :default_status

  def due_state
    return "accepted" if status == "accepted"
    return "submitted" if status == "submitted"
    return "needs_attention" if status == "needs_attention"
    return "in_progress" if status == "in_progress"

    regulatory_filing&.due_state || status
  end

  private
    def default_status
      self.status ||= regulatory_filing&.due_state || "upcoming"
    end

    def same_organization
      if regulatory_filing.present? && regulatory_filing.organization_id != organization_id
        errors.add(:regulatory_filing, I18n.t("errors.messages.same_organisation"))
      end

      return if attached_document.blank? || attached_document.organization_id == organization_id

      errors.add(:attached_document, I18n.t("errors.messages.same_organisation"))
    end
end
