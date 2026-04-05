class DisputeDecision < ApplicationRecord
  OUTCOMES = %w[upheld dismissed settled referred other].freeze

  belongs_to :dispute
  belongs_to :decided_by, class_name: "Member", optional: true

  validates :outcome, presence: true, inclusion: { in: OUTCOMES }
  validate :decided_by_belongs_to_same_organization

  before_validation :default_decided_at
  after_save :update_dispute_status!

  private
    def default_decided_at
      self.decided_at ||= Time.current
    end

    def update_dispute_status!
      dispute.update!(status: "resolved", closed_at: dispute.closed_at || decided_at)
    end

    def decided_by_belongs_to_same_organization
      return if decided_by.blank? || decided_by.organization_id == dispute.organization_id

      errors.add(:decided_by, I18n.t("errors.messages.same_organisation"))
    end
end
