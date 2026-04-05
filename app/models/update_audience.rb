class UpdateAudience < ApplicationRecord
  belongs_to :organization
  belongs_to :publication, class_name: "Update", foreign_key: :update_id, inverse_of: :update_audiences
  belongs_to :group, optional: true

  KINDS = %w[all_members committee officers group].freeze

  validates :kind, presence: true, inclusion: { in: KINDS }
  validate :group_requirement_matches_kind
  validate :belongs_to_same_organization

  def label
    case kind
    when "all_members"
      "All members"
    when "committee"
      "Committee"
    when "officers"
      "Officers"
    when "group"
      group&.name || "Group"
    else
      kind.to_s.humanize
    end
  end

  def recipients
    case kind
    when "all_members"
      organization.members.active
    when "committee"
      committee_members
    when "officers"
      organization.members.active_officers
    when "group"
      organization.members.active
        .joins(:group_memberships)
        .merge(Group.active)
        .where(group_memberships: { group_id: group_id })
        .distinct
    else
      organization.members.none
    end
  end

  private
    def committee_members
      ids = organization.members.active_committee.pluck(:id) | organization.members.active_officers.pluck(:id)
      organization.members.active.where(id: ids)
    end

    def group_requirement_matches_kind
      if kind == "group" && group.blank?
        errors.add(:group, "must be selected for a group audience")
      end

      if kind != "group" && group.present?
        errors.add(:group, "must be blank unless the audience is a group")
      end
    end

    def belongs_to_same_organization
      return if publication.blank?

      errors.add(:publication, I18n.t("errors.messages.same_organisation")) unless publication.organization_id == organization_id

      return if group.blank?

      errors.add(:group, I18n.t("errors.messages.same_organisation")) unless group.organization_id == organization_id
    end
end
