class OperationalEvent < ApplicationRecord
  belongs_to :organization
  belongs_to :group, optional: true

  has_many :operational_requirements, dependent: :destroy
  has_many :operational_role_definitions, through: :operational_requirements
  has_many :availability_responses, dependent: :destroy
  has_many :roster_assignments, dependent: :destroy
  has_many :document_links, as: :linkable, dependent: :destroy
  has_many :documents, through: :document_links

  EVENT_TYPES = %w[running_day open_day working_bee operations_day].freeze
  STATUSES = %w[draft active completed cancelled].freeze

  validates :title, :event_type, :starts_at, :ends_at, :status, presence: true
  validates :event_type, inclusion: { in: EVENT_TYPES }
  validates :status, inclusion: { in: STATUSES }
  validate :ends_after_start
  validate :group_belongs_to_same_organisation

  scope :reverse_chronological, -> { order(starts_at: :desc, created_at: :desc) }
  scope :upcoming, -> { where("ends_at >= ?", Time.current).order(:starts_at) }
  scope :active_roster, -> { where(status: %w[draft active]) }

  before_validation :default_status

  def draft?
    status == "draft"
  end

  def active?
    status == "active"
  end

  def completed?
    status == "completed"
  end

  def cancelled?
    status == "cancelled"
  end

  def relevant_members
    scope = group.present? ? group.members : organization.members
    scope.active.alphabetically
  end

  def availability_response_for(member)
    availability_responses.find_or_initialize_by(member:)
  end

  def members_with_positive_availability
    relevant_members.where(id: availability_responses.available_for_assignment.select(:member_id))
  end

  def missing_response_members
    relevant_members.where.not(id: availability_responses.select(:member_id))
  end

  def assignments_awaiting_confirmation
    roster_assignments.awaiting_confirmation.includes(:member, :operational_role_definition)
  end

  def declined_assignments
    roster_assignments.declined.includes(:member, :operational_role_definition)
  end

  def gap_rows
    operational_requirements.includes(:operational_role_definition).map do |requirement|
      {
        requirement:,
        filled_count: requirement.filled_count,
        missing_count: requirement.missing_count
      }
    end
  end

  def gap_count
    gap_rows.sum { |row| row[:missing_count] }
  end

  def pending_response_count
    missing_response_members.count
  end

  def required_positions_count
    operational_requirements.sum(:required_count)
  end

  def filled_positions_count
    roster_assignments.covering.count
  end

  def roster_risk?
    gap_count.positive? || declined_assignments.any? || assignments_awaiting_confirmation.any?
  end

  def request_availability!(requested_by:)
    ensure_email_delivery_configured!
    ensure_relevant_members_exist!

    AvailabilityRequestJob.perform_later(organization_id, id, requested_by.id)
  end

  def send_assignment_notifications!(requested_by:)
    ensure_email_delivery_configured!
    ensure_assignments_exist!

    RosterAssignmentNotificationJob.perform_later(organization_id, id, requested_by.id)
  end

  def send_reminders!(requested_by:)
    ensure_email_delivery_configured!
    ensure_reminder_targets_exist!

    RosterReminderJob.perform_later(organization_id, id, requested_by.id)
  end

  def assignments_for(member)
    roster_assignments.where(member:).includes(:operational_role_definition)
  end

  def availability_request_recipients
    missing_response_members
  end

  def assignment_notification_targets
    roster_assignments.assigned.includes(:member, :operational_role_definition)
  end

  def reminder_targets
    {
      missing_availability: missing_response_members,
      unconfirmed_assignments: assignments_awaiting_confirmation
    }
  end

  def send_availability_requests_now!
    sent_count = 0

    availability_request_recipients.each do |member|
      deliver_roster_mail(
        mailer_action: :availability_request,
        member:,
        module_name: "roster.availability_request"
      )
      sent_count += 1
    end

    update!(availability_requested_at: Time.current) if sent_count.positive?
    sent_count
  end

  def send_assignment_notifications_now!
    sent_count = 0

    assignment_notification_targets.each do |assignment|
      deliver_roster_mail(
        mailer_action: :assignment_notification,
        member: assignment.member,
        assignment:,
        module_name: "roster.assignment_notification"
      )
      sent_count += 1
    end

    update!(assignment_notifications_sent_at: Time.current) if sent_count.positive?
    sent_count
  end

  def send_reminders_now!
    sent_count = 0

    reminder_targets[:missing_availability].each do |member|
      deliver_roster_mail(
        mailer_action: :availability_reminder,
        member:,
        module_name: "roster.availability_reminder"
      )
      sent_count += 1
    end

    reminder_targets[:unconfirmed_assignments].each do |assignment|
      deliver_roster_mail(
        mailer_action: :assignment_reminder,
        member: assignment.member,
        assignment:,
        module_name: "roster.assignment_reminder"
      )
      sent_count += 1
    end

    update!(reminder_sent_at: Time.current) if sent_count.positive?
    sent_count
  end

  private
    def default_status
      self.status ||= "draft"
    end

    def ends_after_start
      return if starts_at.blank? || ends_at.blank?

      errors.add(:ends_at, "must be after the start time") if ends_at <= starts_at
    end

    def group_belongs_to_same_organisation
      return if group.blank?

      errors.add(:group, I18n.t("errors.messages.same_organisation")) unless group.organization_id == organization_id
    end

    def ensure_email_delivery_configured!
      return if organization.settings_resolver.email_ready?

      errors.add(:base, "Email delivery is not configured for this environment. Update the sender details or SMTP settings first.")
      raise ActiveRecord::RecordInvalid, self
    end

    def ensure_relevant_members_exist!
      return if relevant_members.exists?

      errors.add(:base, "No active members match this event yet.")
      raise ActiveRecord::RecordInvalid, self
    end

    def ensure_assignments_exist!
      return if assignment_notification_targets.exists?

      errors.add(:base, "Create at least one assigned roster entry before sending notifications.")
      raise ActiveRecord::RecordInvalid, self
    end

    def ensure_reminder_targets_exist!
      return if reminder_targets[:missing_availability].exists? || reminder_targets[:unconfirmed_assignments].exists?

      errors.add(:base, "There are no outstanding availability or confirmation reminders for this event.")
      raise ActiveRecord::RecordInvalid, self
    end

    def deliver_roster_mail(mailer_action:, member:, assignment: nil, module_name:)
      RosterMailer.with(
        organization:,
        event: self,
        member:,
        assignment:
      ).public_send(mailer_action).deliver_now
    rescue StandardError => error
      SystemError.capture!(
        error:,
        module_name:,
        severity: "error",
        organization:,
        source: self,
        context: {
          member_id: member.id,
          email: member.email,
          roster_assignment_id: assignment&.id
        }
      )
    end
end
