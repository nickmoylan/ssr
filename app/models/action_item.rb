class ActionItem < ApplicationRecord
  belongs_to :organization
  belongs_to :meeting, optional: true
  belongs_to :decision, optional: true
  belongs_to :group, optional: true
  belongs_to :owner, class_name: "Member"

  has_one :compliance_action, dependent: :destroy
  has_many :document_links, as: :linkable, dependent: :destroy
  has_many :documents, through: :document_links
  has_many :notifications, as: :source, dependent: :destroy

  STATUSES = %w[open in_progress done].freeze

  validates :title, :status, :due_on, presence: true
  validates :status, inclusion: { in: STATUSES }
  validate :belongs_to_same_organization

  scope :alphabetically, -> { order(:due_on, :title) }
  scope :open_items, -> { where(status: %w[open in_progress]) }
  scope :overdue, -> { open_items.where("due_on < ?", Date.current) }
  scope :with_status, ->(status) { status.present? ? where(status:) : all }
  scope :with_group, ->(group_id) { group_id.present? ? where(group_id:) : all }
  scope :due_from, ->(from) { from.present? ? where("due_on >= ?", from) : all }
  scope :due_to, ->(to) { to.present? ? where("due_on <= ?", to) : all }

  before_validation :default_status
  before_save :stamp_completed_on

  def self.filtered(params)
    alphabetically
      .with_group(params[:group_id])
      .with_status(params[:status])
      .due_from(parse_date(params[:from]))
      .due_to(parse_date(params[:to]))
  end

  def done?
    status == "done"
  end

  def overdue?
    due_on.present? && due_on < Date.current && !done?
  end

  def status_badge
    return "Done" if done?
    return "Overdue" if overdue?

    status.humanize
  end

  def mark_done!
    update!(status: "done")
  end

  private
    def default_status
      self.status ||= "open"
      self.group ||= decision&.group || meeting&.group
    end

    def stamp_completed_on
      self.completed_on = done? ? (completed_on || Date.current) : nil
    end

    def belongs_to_same_organization
      return if owner.blank?

      errors.add(:owner, I18n.t("errors.messages.same_organisation")) unless owner.organization_id == organization_id
      errors.add(:meeting, I18n.t("errors.messages.same_organisation")) if meeting && meeting.organization_id != organization_id
      errors.add(:decision, I18n.t("errors.messages.same_organisation")) if decision && decision.organization_id != organization_id
      errors.add(:group, I18n.t("errors.messages.same_organisation")) if group && group.organization_id != organization_id
    end

    def self.parse_date(value)
      return if value.blank?

      Date.parse(value.to_s)
    rescue Date::Error
      nil
    end
end
