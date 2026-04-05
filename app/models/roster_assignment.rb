class RosterAssignment < ApplicationRecord
  belongs_to :operational_event
  belongs_to :operational_role_definition
  belongs_to :member

  STATUSES = %w[proposed assigned accepted declined withdrawn].freeze

  validates :status, inclusion: { in: STATUSES }
  validates :member_id, uniqueness: { scope: [ :operational_event_id, :operational_role_definition_id ] }
  validate :member_belongs_to_same_organisation
  validate :role_belongs_to_same_organisation
  validate :role_is_required_for_event
  validate :member_has_responded_for_event
  validate :member_is_not_unavailable

  scope :ordered, -> do
    joins(:member, :operational_role_definition)
      .includes(:member, :operational_role_definition)
      .order("operational_role_definitions.sort_order ASC", "members.last_name ASC", "members.first_name ASC")
  end
  scope :assigned, -> { where(status: "assigned") }
  scope :awaiting_confirmation, -> { where(status: %w[proposed assigned]) }
  scope :accepted, -> { where(status: "accepted") }
  scope :declined, -> { where(status: "declined") }
  scope :covering, -> { where(status: %w[assigned accepted]) }

  before_validation :default_assignment_state

  def accept!
    update!(status: "accepted", responded_at: Time.current)
  end

  def decline!
    update!(status: "declined", responded_at: Time.current)
  end

  def proposed?
    status == "proposed"
  end

  def assigned?
    status == "assigned"
  end

  def accepted?
    status == "accepted"
  end

  def declined?
    status == "declined"
  end

  private
    def default_assignment_state
      self.status ||= "assigned"
      self.assigned_at ||= Time.current if status.present?
    end

    def member_belongs_to_same_organisation
      return if member.blank? || operational_event.blank?

      errors.add(:member, I18n.t("errors.messages.same_organisation")) unless member.organization_id == operational_event.organization_id
    end

    def role_belongs_to_same_organisation
      return if operational_role_definition.blank? || operational_event.blank?

      errors.add(:operational_role_definition, I18n.t("errors.messages.same_organisation")) unless operational_role_definition.organization_id == operational_event.organization_id
    end

    def role_is_required_for_event
      return if operational_role_definition.blank? || operational_event.blank?
      return if operational_event.operational_requirements.exists?(operational_role_definition:)

      errors.add(:operational_role_definition, "must be added to the event requirements before it can be assigned")
    end

    def member_has_responded_for_event
      return if member.blank? || operational_event.blank?

      return if operational_event.availability_responses.exists?(member:)

      errors.add(:member, "must respond to availability before they can be assigned")
    end

    def member_is_not_unavailable
      return if member.blank? || operational_event.blank?

      response = operational_event.availability_responses.find_by(member:)
      return if response.blank? || !response.unavailable?

      errors.add(:member, "is marked unavailable for this event")
    end
end
