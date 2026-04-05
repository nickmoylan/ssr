class MinuteRecord < ApplicationRecord
  STATES = %w[draft circulated approved corrected].freeze

  belongs_to :organization
  belongs_to :meeting
  belongs_to :capture_session, optional: true
  belongs_to :created_by, class_name: "Member"
  belongs_to :approved_by_meeting, class_name: "Meeting", optional: true
  belongs_to :approval_decision, class_name: "Decision", optional: true
  belongs_to :corrected_from, class_name: "MinuteRecord", optional: true

  has_many :corrections, class_name: "MinuteRecord", foreign_key: :corrected_from_id, dependent: :nullify
  has_many :notifications, as: :source, dependent: :destroy

  validates :title, :state, :version_number, presence: true
  validates :state, inclusion: { in: STATES }
  validates :version_number, numericality: { greater_than: 0 }
  validate :same_organization_records

  before_validation :default_attributes

  scope :latest, -> { order(created_at: :desc) }
  scope :circulated, -> { where(state: "circulated") }
  scope :approved, -> { where(state: "approved") }
  scope :pending_approval, -> { where(state: "circulated") }

  def circulated?
    state == "circulated"
  end

  def approved?
    state == "approved"
  end

  def draft?
    state == "draft"
  end

  def version_label
    "Version #{version_number}"
  end

  def circulate!
    update!(state: "circulated", circulated_at: Time.current)
  end

  def approve!(approved_by_meeting:, approved_by_member:)
    transaction do
      decision = organization.decisions.create!(
        meeting: approved_by_meeting,
        group: approved_by_meeting.group,
        creator: approved_by_member,
        title: "Approve minutes for #{meeting.title}",
        summary: "Minutes #{version_label.downcase} for #{meeting.title} were approved.",
        status: "approved",
        proposed_on: approved_by_meeting.held_on,
        decided_on: approved_by_meeting.held_on
      )

      update!(
        state: "approved",
        approved_at: Time.current,
        approved_by_meeting:,
        approval_decision: decision
      )
    end
  end

  def create_correction!(attributes, created_by:)
    transaction do
      update!(state: "corrected", corrected_at: Time.current)

      meeting.minute_records.create!(
        attributes.merge(
          organization:,
          capture_session:,
          created_by:,
          corrected_from: self,
          version_number: version_number + 1,
          state: "draft"
        )
      )
    end
  end

  private
    def default_attributes
      self.state ||= "draft"
      self.version_number ||= meeting&.minute_records&.maximum(:version_number).to_i + 1
      self.title ||= "Minutes for #{meeting&.title}"
    end

    def same_organization_records
      errors.add(:meeting, I18n.t("errors.messages.same_organisation")) if meeting && meeting.organization_id != organization_id
      errors.add(:capture_session, I18n.t("errors.messages.same_organisation")) if capture_session && capture_session.organization_id != organization_id
      errors.add(:created_by, I18n.t("errors.messages.same_organisation")) if created_by && created_by.organization_id != organization_id
      errors.add(:approved_by_meeting, I18n.t("errors.messages.same_organisation")) if approved_by_meeting && approved_by_meeting.organization_id != organization_id
      errors.add(:approval_decision, I18n.t("errors.messages.same_organisation")) if approval_decision && approval_decision.organization_id != organization_id
      errors.add(:corrected_from, I18n.t("errors.messages.same_organisation")) if corrected_from && corrected_from.organization_id != organization_id
    end
end
