class DocumentLink < ApplicationRecord
  RELATIONSHIP_TYPES = %w[reference minutes evidence attachment briefing correspondence].freeze
  LINKABLE_TYPES = %w[
    Meeting
    Decision
    ActionItem
    ComplianceFinding
    OperationalEvent
    Member
    Dispute
    InterestDisclosure
    RegulatoryFiling
    FinancialStatementRecord
    AnnualReturnRecord
    OfficerAppointment
  ].freeze

  belongs_to :document
  belongs_to :linkable, polymorphic: true

  validates :relationship_type, inclusion: { in: RELATIONSHIP_TYPES }
  validates :linkable_type, inclusion: { in: LINKABLE_TYPES }
  validate :same_organization

  scope :latest, -> { order(created_at: :desc) }

  def relationship_label
    relationship_type.humanize
  end

  private
    def same_organization
      return if linkable.blank?

      errors.add(:linkable, I18n.t("errors.messages.same_organisation")) if linkable.organization_id != document.organization_id
    end
end
