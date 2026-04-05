class DecisionApproval < ApplicationRecord
  belongs_to :organization
  belongs_to :decision
  belongs_to :approver, class_name: "Member"

  STATUSES = %w[pending approved rejected].freeze

  validates :status, inclusion: { in: STATUSES }
  validates :approver_id, uniqueness: { scope: :decision_id }
  validate :belongs_to_same_organization

  before_validation :default_status

  def approve!(comment: nil)
    update!(status: "approved", decided_at: Time.current, comment:)
    decision.refresh_status!
  end

  def reject!(comment: nil)
    update!(status: "rejected", decided_at: Time.current, comment:)
    decision.refresh_status!
  end

  def approved?
    status == "approved"
  end

  def rejected?
    status == "rejected"
  end

  def pending?
    status == "pending"
  end

  private
    def default_status
      self.status ||= "pending"
    end

    def belongs_to_same_organization
      return if decision.blank? || approver.blank?

      errors.add(:decision, I18n.t("errors.messages.same_organisation")) unless decision.organization_id == organization_id
      errors.add(:approver, I18n.t("errors.messages.same_organisation")) unless approver.organization_id == organization_id
    end
end
