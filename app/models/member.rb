class Member < ApplicationRecord
  belongs_to :organization
  belongs_to :user, optional: true

  has_many :memberships, dependent: :destroy
  has_many :group_memberships, dependent: :destroy
  has_many :groups, through: :group_memberships
  has_many :role_assignments, dependent: :destroy
  has_many :role_definitions, through: :role_assignments
  has_many :officer_appointments, dependent: :destroy
  has_many :officer_role_definitions, through: :officer_appointments, source: :role_definition
  has_many :created_decisions, class_name: "Decision", foreign_key: :creator_id, dependent: :nullify
  has_many :owned_action_items, class_name: "ActionItem", foreign_key: :owner_id, dependent: :nullify
  has_many :decision_approvals, foreign_key: :approver_id, dependent: :destroy
  has_many :availability_responses, dependent: :destroy
  has_many :roster_assignments, dependent: :destroy
  has_many :created_meeting_links, class_name: "MeetingLink", foreign_key: :created_by_id, dependent: :restrict_with_error
  has_many :ai_runs, foreign_key: :user_id, dependent: :restrict_with_error
  has_many :uploaded_documents, class_name: "Document", foreign_key: :uploaded_by_id, dependent: :restrict_with_error
  has_many :uploaded_document_versions, class_name: "DocumentVersion", foreign_key: :uploaded_by_id, dependent: :restrict_with_error
  has_many :requested_document_conversions, class_name: "DocumentConversion", foreign_key: :requested_by_id, dependent: :restrict_with_error
  has_many :capture_sessions, foreign_key: :created_by_id, dependent: :restrict_with_error
  has_many :meeting_inputs, foreign_key: :captured_by_id, dependent: :restrict_with_error
  has_many :meeting_recordings, foreign_key: :uploaded_by_id, dependent: :restrict_with_error
  has_many :minute_records, foreign_key: :created_by_id, dependent: :restrict_with_error
  has_many :notifications, foreign_key: :user_id, dependent: :destroy
  has_many :document_links, as: :linkable, dependent: :destroy
  has_many :documents, through: :document_links

  STATUSES = %w[active archived].freeze
  FINANCIAL_STATUSES = %w[financial unfinancial].freeze

  validates :first_name, :last_name, :email, :status, presence: true
  validates :email, uniqueness: { scope: :organization_id }, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :status, inclusion: { in: STATUSES }
  validates :financial_status, inclusion: { in: FINANCIAL_STATUSES }

  scope :alphabetically, -> { order(:last_name, :first_name) }
  scope :active, -> { where(status: "active") }
  scope :active_committee, -> do
    active
      .joins(role_assignments: :role_definition)
      .merge(RoleAssignment.active)
      .where(role_definitions: { category: "governance" })
      .distinct
  end
  scope :active_officers, -> do
    active
      .joins(:officer_appointments)
      .merge(OfficerAppointment.active)
      .distinct
  end

  before_validation :normalize_email
  before_validation :default_status
  before_save :stamp_financial_status_updated_on

  def name
    [first_name, last_name].compact.join(" ")
  end

  def active?
    status == "active"
  end

  def financial?
    financial_status == "financial"
  end

  def unfinancial?
    financial_status == "unfinancial"
  end

  def active_membership
    memberships.active.order(starts_on: :desc).first
  end

  def membership_class
    active_membership&.membership_class
  end

  def active_group_memberships
    group_memberships.includes(:group).merge(Group.where(active: true))
  end

  def active_role_assignments
    role_assignments.active.includes(:role_definition)
  end

  def active_officer_appointments
    officer_appointments.active.includes(:role_definition)
  end

  def role_kinds
    active_role_assignments.filter_map { |assignment| assignment.role_definition.canonical_kind } +
      active_officer_appointments.filter_map { |appointment| appointment.role_definition.canonical_kind }
  end

  def officer?
    active_officer_appointments.any?
  end

  def eligible_to_vote?
    active_membership&.membership_class&.voting_rights? && (!organization.settings_resolver.financial_membership_required_for_voting? || financial?)
  end

  def eligible_for_office?
    active_membership&.membership_class&.eligible_for_office? && (!organization.settings_resolver.financial_membership_required_for_office? || financial?)
  end

  def membership_eligibility_summary
    return "No active membership" if active_membership.blank?
    return "Unfinancial member" if unfinancial?
    return "Not eligible for office" unless eligible_for_office?
    return "No voting rights" unless eligible_to_vote?

    "Eligible and financial"
  end

  def can_manage_members?
    return false unless active?
    return Current.organization_membership.can_manage_members? if Current.organization_membership&.organization_id == organization_id

    officer? || (role_kinds & organization.settings_resolver.management_canonical_kinds).any?
  end

  def can_manage_governance?
    return false unless active?
    return Current.organization_membership.can_manage_governance? if Current.organization_membership&.organization_id == organization_id

    can_manage_members?
  end

  def can_manage_communications?
    return false unless active?
    return Current.organization_membership.can_manage_communications? if Current.organization_membership&.organization_id == organization_id

    can_manage_members?
  end

  def can_manage_roster?
    return false unless active?
    return Current.organization_membership.can_manage_roster? if Current.organization_membership&.organization_id == organization_id

    can_manage_members?
  end

  def can_manage_documents?
    return false unless active?
    return Current.organization_membership.can_manage_documents? if Current.organization_membership&.organization_id == organization_id

    can_manage_members? || can_manage_governance? || can_manage_communications? || can_manage_roster?
  end

  def assign_membership_class!(membership_class_id, starts_on: Date.current)
    selected_id = membership_class_id.presence
    memberships.active.where.not(membership_class_id: selected_id).find_each do |membership|
      membership.update!(ends_on: starts_on - 1.day, status: "ended")
    end

    return if selected_id.blank?
    return if memberships.active.exists?(membership_class_id: selected_id)

    memberships.create!(
      organization:,
      membership_class_id: selected_id,
      starts_on:,
      status: "active"
    )
  end

  def sync_group_memberships!(group_ids)
    target_ids = Array(group_ids).reject(&:blank?).map(&:to_i).uniq
    current_ids = group_memberships.pluck(:group_id)

    (target_ids - current_ids).each do |group_id|
      group_memberships.create!(organization:, group_id:)
    end

    group_memberships.where.not(group_id: target_ids).destroy_all
  end

  def sync_role_assignments!(role_definition_ids, starts_on: Date.current)
    sync_assignments!(
      collection: role_assignments.active,
      target_ids: role_definition_ids,
      create_with: ->(role_definition_id) do
        role_assignments.create!(
          organization:,
          role_definition_id:,
          starts_on:,
          notes: "Assigned from member profile"
        )
      end
    )
  end

  def sync_officer_appointments!(role_definition_ids, starts_on: Date.current)
    sync_assignments!(
      collection: officer_appointments.active,
      target_ids: role_definition_ids,
      create_with: ->(role_definition_id) do
        officer_appointments.create!(
          organization:,
          role_definition_id:,
          appointed_on: starts_on,
          term_started_on: starts_on,
          notes: "Appointed from member profile"
        )
      end
    )
  end

  private
    def default_status
      self.status ||= "active"
      self.financial_status ||= "financial"
      self.financial_status_updated_on ||= Date.current if financial_status.present?
    end

    def normalize_email
      self.email = email.to_s.downcase.strip
    end

    def stamp_financial_status_updated_on
      self.financial_status_updated_on = Date.current if will_save_change_to_financial_status?
    end

    def sync_assignments!(collection:, target_ids:, create_with:)
      ids = Array(target_ids).reject(&:blank?).map(&:to_i).uniq
      current_ids = collection.pluck(:role_definition_id)

      (ids - current_ids).each { |role_definition_id| create_with.call(role_definition_id) }

      collection.where.not(role_definition_id: ids).find_each do |record|
        record.update!(ends_on: Date.yesterday) if record.respond_to?(:ends_on)
        if record.respond_to?(:term_ended_on)
          attributes = { term_ended_on: Date.yesterday }
          attributes[:status] = "ended" if record.respond_to?(:status)
          record.update!(attributes)
        end
      end
    end
end
