class ClauseMapping < ApplicationRecord
  STATUSES = %w[aligned partial unclear gap].freeze

  belongs_to :constitution_clause
  belongs_to :compliance_requirement
  belongs_to :reviewed_by, class_name: "Member", optional: true

  validates :status, presence: true, inclusion: { in: STATUSES }
  validates :compliance_requirement_id, uniqueness: { scope: :constitution_clause_id }
  validate :reviewer_belongs_to_same_organization

  scope :latest, -> { order(updated_at: :desc, created_at: :desc) }

  before_validation :default_status

  private
    def default_status
      self.status ||= "unclear"
    end

    def reviewer_belongs_to_same_organization
      return if reviewed_by.blank?
      return if reviewed_by.organization_id == constitution_clause.organization_id

      errors.add(:reviewed_by, I18n.t("errors.messages.same_organisation"))
    end
end
