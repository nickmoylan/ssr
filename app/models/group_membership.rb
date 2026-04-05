class GroupMembership < ApplicationRecord
  belongs_to :organization
  belongs_to :group
  belongs_to :member

  validates :member_id, uniqueness: { scope: :group_id }
  validate :belongs_to_same_organization

  private
    def belongs_to_same_organization
      return if group.blank? || member.blank?

      errors.add(:group, I18n.t("errors.messages.same_organisation")) unless group.organization_id == organization_id
      errors.add(:member, I18n.t("errors.messages.same_organisation")) unless member.organization_id == organization_id
    end
end
