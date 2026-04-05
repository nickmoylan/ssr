class UpdateDelivery < ApplicationRecord
  belongs_to :organization
  belongs_to :publication, class_name: "Update", foreign_key: :update_id, inverse_of: :update_deliveries
  belongs_to :member

  STATUSES = %w[pending sent failed].freeze

  validates :email, :status, presence: true
  validates :status, inclusion: { in: STATUSES }
  validate :belongs_to_same_organization

  scope :latest, -> { order(created_at: :desc) }

  private
    def belongs_to_same_organization
      return if publication.blank? || member.blank?

      errors.add(:publication, I18n.t("errors.messages.same_organisation")) unless publication.organization_id == organization_id
      errors.add(:member, I18n.t("errors.messages.same_organisation")) unless member.organization_id == organization_id
    end
end
