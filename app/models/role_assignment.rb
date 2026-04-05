class RoleAssignment < ApplicationRecord
  belongs_to :organization
  belongs_to :role_definition
  belongs_to :member

  validates :starts_on, presence: true
  validate :belongs_to_same_organization

  scope :active, -> { where("ends_on IS NULL OR ends_on >= ?", Date.current) }

  before_validation :default_starts_on

  private
    def default_starts_on
      self.starts_on ||= Date.current
    end

    def belongs_to_same_organization
      return if role_definition.blank? || member.blank?

      errors.add(:role_definition, I18n.t("errors.messages.same_organisation")) unless role_definition.organization_id == organization_id
      errors.add(:member, I18n.t("errors.messages.same_organisation")) unless member.organization_id == organization_id
    end
end
