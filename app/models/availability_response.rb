class AvailabilityResponse < ApplicationRecord
  belongs_to :operational_event
  belongs_to :member

  STATUSES = %w[available unavailable prefer_not].freeze

  validates :status, inclusion: { in: STATUSES }
  validates :member_id, uniqueness: { scope: :operational_event_id }
  validate :member_belongs_to_same_organisation

  scope :ordered, -> { includes(:member).references(:member).merge(Member.alphabetically) }
  scope :available_for_assignment, -> { where(status: %w[available prefer_not]) }

  before_validation :stamp_responded_at

  def available?
    status == "available"
  end

  def unavailable?
    status == "unavailable"
  end

  def prefer_not?
    status == "prefer_not"
  end

  private
    def stamp_responded_at
      self.responded_at ||= Time.current if status.present?
    end

    def member_belongs_to_same_organisation
      return if member.blank? || operational_event.blank?

      errors.add(:member, I18n.t("errors.messages.same_organisation")) unless member.organization_id == operational_event.organization_id
    end
end
