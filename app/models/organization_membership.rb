class OrganizationMembership < ApplicationRecord
  ROLES = %w[
    org_admin
    president
    secretary
    treasurer
    committee_member
    operations_manager
    communications_editor
    member
  ].freeze

  belongs_to :user
  belongs_to :organization
  belongs_to :member, optional: true

  validates :role, presence: true, inclusion: { in: ROLES }
  validates :user_id, uniqueness: { scope: :organization_id }
  validate :member_belongs_to_same_organization
  validate :accepted_membership_requires_active_member

  scope :active, -> { where(active: true) }
  scope :accepted, -> { where.not(accepted_at: nil) }
  scope :latest, -> { order(updated_at: :desc, created_at: :desc) }
  scope :with_active_member, -> { joins(:member).where(members: { status: "active" }) }

  def accepted?
    accepted_at.present?
  end

  def can_manage_settings?
    role.in?(%w[org_admin president secretary treasurer])
  end

  def can_manage_members?
    role.in?(%w[org_admin president secretary])
  end

  def can_manage_governance?
    role.in?(%w[org_admin president secretary treasurer committee_member])
  end

  def can_manage_communications?
    role.in?(%w[org_admin president secretary communications_editor])
  end

  def can_manage_roster?
    role.in?(%w[org_admin president secretary operations_manager])
  end

  def can_manage_documents?
    can_manage_settings? || can_manage_members? || can_manage_governance? || can_manage_communications? || can_manage_roster?
  end

  def governance_actor?
    can_manage_governance? || can_manage_settings?
  end

  private
    def member_belongs_to_same_organization
      return if member.blank?
      return if member.organization_id == organization_id

      errors.add(:member, I18n.t("errors.messages.same_organisation"))
    end

    def accepted_membership_requires_active_member
      return unless active? && accepted?
      return if member.present? && member.active?

      errors.add(:member, "must be present and active for an accepted membership")
    end
end
