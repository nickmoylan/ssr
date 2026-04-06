class Decision < ApplicationRecord
  belongs_to :organization
  belongs_to :meeting, optional: true
  belongs_to :group, optional: true
  belongs_to :creator, class_name: "Member"

  has_many :decision_approvals, dependent: :destroy
  has_many :approvers, through: :decision_approvals, source: :approver
  has_many :action_items, dependent: :nullify
  has_many :minute_entries, dependent: :nullify
  has_many :notifications, as: :source, dependent: :destroy
  has_many :document_links, as: :linkable, dependent: :destroy
  has_many :documents, through: :document_links

  STATUSES = %w[draft pending_approval approved rejected].freeze

  validates :title, :summary, :status, :proposed_on, presence: true
  validates :status, inclusion: { in: STATUSES }
  validate :creator_belongs_to_same_organization

  scope :reverse_chronologically, -> { order(proposed_on: :desc, created_at: :desc) }
  scope :pending_approval, -> { where(status: "pending_approval") }
  scope :with_status, ->(status) { status.present? ? where(status:) : all }
  scope :with_group, ->(group_id) { group_id.present? ? where(group_id:) : all }
  scope :from_date, ->(from) { from.present? ? where("proposed_on >= ?", from) : all }
  scope :to_date, ->(to) { to.present? ? where("proposed_on <= ?", to) : all }

  before_validation :default_status
  before_validation :apply_active_rule_set_escalation

  def self.filtered(params)
    reverse_chronologically
      .with_group(params[:group_id])
      .with_status(params[:status])
      .from_date(parse_date(params[:from]))
      .to_date(parse_date(params[:to]))
  end

  def sync_approvers!(member_ids)
    target_ids = Array(member_ids).reject(&:blank?).map(&:to_i).uniq
    current_ids = decision_approvals.pluck(:approver_id)

    (target_ids - current_ids).each do |member_id|
      decision_approvals.create!(organization:, approver_id: member_id, status: "pending")
    end

    decision_approvals.where.not(approver_id: target_ids).destroy_all
    refresh_status!
  end

  def refresh_status!
    self.status =
      if decision_approvals.empty?
        "draft"
      elsif decision_approvals.any?(&:rejected?)
        "rejected"
      elsif decision_approvals.all?(&:approved?)
        "approved"
      else
        "pending_approval"
      end

    self.decided_on = approved? || rejected? ? Date.current : nil
    save!
  end

  def draft?
    status == "draft"
  end

  def approved?
    status == "approved"
  end

  def rejected?
    status == "rejected"
  end

  def pending_approval?
    status == "pending_approval"
  end

  def source_label
    meeting.present? ? "Meeting decision" : "Async decision"
  end

  def escalation_label
    return "Routine decision" unless requires_general_meeting?

    organization.active_governance_rule_set
      &.decision_escalation_rule_for(meeting_kind: meeting&.meeting_kind, group:)
      &.title || "General meeting required"
  end

  def lifecycle_events
    [
      [ "Proposed", proposed_on&.to_fs(:long) ],
      [ "Approvals assigned", "#{decision_approvals.count} approver#{'s' unless decision_approvals.one?}" ],
      [ "Decided", decided_on&.to_fs(:long) || "Still awaiting outcome" ]
    ]
  end

  def restricted_for_subcommittee?
    group&.subcommittee? && requires_general_meeting?
  end

  private
    def default_status
      self.status ||= "draft"
      self.proposed_on ||= Date.current
      self.group ||= meeting&.group
    end

    def apply_active_rule_set_escalation
      rule_set = organization&.active_governance_rule_set
      return if rule_set.blank?

      self.requires_general_meeting = rule_set.decision_requires_general_meeting?(meeting_kind: meeting&.meeting_kind, group:)
    end

    def creator_belongs_to_same_organization
      return if creator.blank?

      errors.add(:creator, I18n.t("errors.messages.same_organisation")) unless creator.organization_id == organization_id
      errors.add(:meeting, I18n.t("errors.messages.same_organisation")) if meeting && meeting.organization_id != organization_id
      errors.add(:group, I18n.t("errors.messages.same_organisation")) if group && group.organization_id != organization_id
    end

    def self.parse_date(value)
      return if value.blank?

      Date.parse(value.to_s)
    rescue Date::Error
      nil
    end
end
