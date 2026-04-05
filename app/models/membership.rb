class Membership < ApplicationRecord
  belongs_to :organization
  belongs_to :member
  belongs_to :membership_class

  STATUSES = %w[active ended].freeze

  validates :starts_on, :status, presence: true
  validates :status, inclusion: { in: STATUSES }
  validate :belongs_to_same_organization
  validate :ends_after_start

  scope :active, -> { where(status: "active").where("ends_on IS NULL OR ends_on >= ?", Date.current) }

  before_validation :default_status

  private
    def default_status
      self.status ||= "active"
      self.starts_on ||= Date.current
    end

    def belongs_to_same_organization
      return if member.blank? || membership_class.blank?

      errors.add(:member, I18n.t("errors.messages.same_organisation")) unless member.organization_id == organization_id
      errors.add(:membership_class, I18n.t("errors.messages.same_organisation")) unless membership_class.organization_id == organization_id
    end

    def ends_after_start
      return if ends_on.blank? || starts_on.blank?

      errors.add(:ends_on, "must be after the start date") if ends_on < starts_on
    end
end
