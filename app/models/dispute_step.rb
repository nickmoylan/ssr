class DisputeStep < ApplicationRecord
  STEP_TYPES = %w[
    complaint_received
    notice_sent
    response_received
    hearing_scheduled
    hearing_held
    decision_recorded
  ].freeze
  STATUSES = %w[pending completed cancelled].freeze

  belongs_to :dispute
  belongs_to :created_by, class_name: "Member"

  validates :step_type, :title, :status, presence: true
  validates :step_type, inclusion: { in: STEP_TYPES }
  validates :status, inclusion: { in: STATUSES }
  validate :created_by_belongs_to_same_organization

  scope :chronologically, -> { order(:due_on, :created_at) }
  scope :pending, -> { where(status: "pending") }

  before_validation :default_title
  before_validation :default_status
  before_save :stamp_completion

  def overdue?
    due_on.present? && due_on < Date.current && status == "pending"
  end

  private
    def default_title
      self.title ||= step_type.to_s.humanize if step_type.present?
    end

    def default_status
      self.status ||= "pending"
    end

    def stamp_completion
      self.completed_at = status == "completed" ? (completed_at || Time.current) : nil
    end

    def created_by_belongs_to_same_organization
      return if created_by.blank? || created_by.organization_id == dispute.organization_id

      errors.add(:created_by, I18n.t("errors.messages.same_organisation"))
    end
end
