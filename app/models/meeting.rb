class Meeting < ApplicationRecord
  belongs_to :organization
  belongs_to :group, optional: true

  has_many :decisions, dependent: :nullify
  has_many :action_items, dependent: :nullify
  has_many :minute_entries, dependent: :destroy
  has_many :minute_records, -> { order(version_number: :desc, created_at: :desc) }, dependent: :destroy
  has_many :capture_sessions, dependent: :nullify
  has_many :agenda_items, -> { order(:position, :created_at) }, dependent: :destroy
  has_many :meeting_attendances, dependent: :destroy
  has_one :meeting_link, as: :linkable, dependent: :destroy
  has_one :agm_checklist, dependent: :destroy
  has_many :document_links, as: :linkable, dependent: :destroy
  has_many :documents, through: :document_links

  STATUSES = %w[scheduled held archived].freeze
  KINDS = %w[committee agm general special_general subcommittee].freeze

  validates :title, :held_on, :status, :meeting_kind, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :meeting_kind, inclusion: { in: KINDS }
  validates :quorum_override, numericality: { greater_than: 0, allow_nil: true }
  validate :group_belongs_to_same_organization

  scope :reverse_chronologically, -> { order(held_on: :desc, created_at: :desc) }
  scope :with_status, ->(status) { status.present? ? where(status:) : all }
  scope :with_group, ->(group_id) { group_id.present? ? where(group_id:) : all }
  scope :from_date, ->(from) { from.present? ? where("held_on >= ?", from) : all }
  scope :to_date, ->(to) { to.present? ? where("held_on <= ?", to) : all }
  scope :with_kind, ->(meeting_kind) { meeting_kind.present? ? where(meeting_kind:) : all }
  scope :committee_cycle, -> { where(meeting_kind: "committee") }

  before_validation :default_status
  after_initialize :build_default_agm_checklist, if: :new_record?

  def self.filtered(params)
    reverse_chronologically
      .with_group(params[:group_id])
      .with_status(params[:status])
      .with_kind(params[:meeting_kind])
      .from_date(parse_date(params[:from]))
      .to_date(parse_date(params[:to]))
  end

  def agm?
    meeting_kind == "agm"
  end

  def general_meeting?
    meeting_kind.in?(%w[agm general special_general])
  end

  def subcommittee_meeting?
    meeting_kind == "subcommittee" || group&.subcommittee?
  end

  def represented_member_ids
    attendee_ids = meeting_attendances.present_only.pluck(:member_id)
    proxy_ids = meeting_attendances.present_only.where.not(proxy_for_member_id: nil).pluck(:proxy_for_member_id)
    (attendee_ids + proxy_ids).compact.uniq
  end

  def represented_members_count
    represented_member_ids.count
  end

  def quorum_target
    quorum_override.presence || if general_meeting?
      organization.settings_resolver.general_meeting_quorum_count
    else
      organization.settings_resolver.committee_quorum_count
    end
  end

  def quorum_met?
    represented_members_count >= quorum_target
  end

  def quorum_label
    quorum_met? ? "Quorum met" : "Quorum not met"
  end

  def missing_agm_items
    return [] unless agm?

    missing = []
    missing << "Attach the annual report" unless annual_report_document_attached?
    missing << "Attach the financial statements" unless financial_statements_document_attached?
    missing << "Generate the conflicts summary" unless conflicts_summary_generated?
    missing
  end

  def agm_requirements_complete?
    missing_agm_items.empty?
  end

  def annual_report_document_attached?
    document_attached_for?("annual_report")
  end

  def financial_statements_document_attached?
    document_attached_for?("financial_report")
  end

  def conflicts_summary_generated?
    (agm_checklist || build_agm_checklist).conflicts_summary_generated?
  end

  def document_pack
    document_links.latest.includes(document: [ :document_type, :document_category, current_version: { file_attachment: :blob } ])
  end

  def structured_minutes
    minute_entries.ordered.group_by(&:section_type)
  end

  def current_minute_record
    minute_records.where.not(state: "corrected").order(version_number: :desc, created_at: :desc).first
  end

  def pending_minute_approval?
    current_minute_record&.circulated?
  end

  private
    def default_status
      self.status ||= "scheduled"
      self.meeting_kind ||= group&.subcommittee? ? "subcommittee" : "committee"
    end

    def build_default_agm_checklist
      build_agm_checklist unless agm_checklist
    end

    def document_attached_for?(document_type_code)
      documents.joins(:document_type).where(document_types: { code: document_type_code }).exists?
    end

    def group_belongs_to_same_organization
      return if group.blank? || group.organization_id == organization_id

      errors.add(:group, I18n.t("errors.messages.same_organisation"))
    end

    def self.parse_date(value)
      return if value.blank?

      Date.parse(value.to_s)
    rescue Date::Error
      nil
    end
end
