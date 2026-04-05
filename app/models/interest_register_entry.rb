class InterestRegisterEntry < ApplicationRecord
  RELATED_TYPES = %w[Decision Meeting ActionItem].freeze

  belongs_to :organization
  belongs_to :interest_disclosure
  belongs_to :related, polymorphic: true, optional: true

  validates :action_taken, presence: true
  validates :related_type, inclusion: { in: RELATED_TYPES }, allow_blank: true
  validate :same_organization

  scope :latest, -> { order(created_at: :desc) }
  scope :for_related_type, ->(related_type) { related_type.present? ? where(related_type:) : all }

  private
    def same_organization
      if interest_disclosure.present? && interest_disclosure.organization_id != organization_id
        errors.add(:interest_disclosure, I18n.t("errors.messages.same_organisation"))
      end

      return unless related.present?
      return if related.organization_id == organization_id

      errors.add(:related, I18n.t("errors.messages.same_organisation"))
    end
end
