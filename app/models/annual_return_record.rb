class AnnualReturnRecord < ApplicationRecord
  STATUSES = %w[upcoming due overdue in_progress submitted accepted needs_attention].freeze

  belongs_to :organization
  belongs_to :regulatory_filing, optional: true
  belongs_to :attached_document, class_name: "Document", optional: true

  has_many :document_links, as: :linkable, dependent: :destroy
  has_many :documents, through: :document_links

  validates :period_start, :period_end, :due_on, :status, presence: true
  validates :status, inclusion: { in: STATUSES }
  validate :same_organization

  before_validation :default_status
  before_validation :normalize_status_from_submission

  def due_state
    return "accepted" if status == "accepted"
    return "submitted" if submitted_on.present? || status == "submitted"
    return "needs_attention" if status == "needs_attention"
    return "in_progress" if status == "in_progress"
    return "overdue" if due_on < Date.current
    return "due" if due_on <= Date.current + organization.settings_resolver.filing_warning_threshold_days.days

    "upcoming"
  end

  private
    def default_status
      self.status ||= "upcoming"
    end

    def normalize_status_from_submission
      return unless submitted_on.present?
      return unless status.blank? || status.in?(%w[upcoming due overdue in_progress])

      self.status = "submitted"
    end

    def same_organization
      if regulatory_filing.present? && regulatory_filing.organization_id != organization_id
        errors.add(:regulatory_filing, I18n.t("errors.messages.same_organisation"))
      end

      return if attached_document.blank? || attached_document.organization_id == organization_id

      errors.add(:attached_document, I18n.t("errors.messages.same_organisation"))
    end
end
