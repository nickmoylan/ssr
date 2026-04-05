class Dispute < ApplicationRecord
  STATUSES = %w[draft open under_review awaiting_response resolved closed].freeze

  belongs_to :organization
  belongs_to :created_by, class_name: "Member"
  belongs_to :source, polymorphic: true, optional: true

  has_many :dispute_parties, dependent: :destroy
  has_many :dispute_steps, dependent: :destroy
  has_one :dispute_decision, dependent: :destroy
  has_many :document_links, as: :linkable, dependent: :destroy
  has_many :documents, through: :document_links

  validates :title, :status, :opened_at, presence: true
  validates :status, inclusion: { in: STATUSES }
  validate :created_by_belongs_to_same_organization
  validate :source_belongs_to_same_organization

  scope :latest, -> { order(opened_at: :desc, created_at: :desc) }
  scope :open_cases, -> { where(status: %w[open under_review awaiting_response]) }
  scope :with_status, ->(status) { status.present? ? where(status:) : all }
  scope :searching, ->(query) do
    if query.present?
      where("disputes.title ILIKE :term OR disputes.summary ILIKE :term", term: "%#{sanitize_sql_like(query)}%")
    else
      all
    end
  end

  before_validation :default_status
  before_validation :default_opened_at

  def next_due_step
    dispute_steps.pending.where.not(due_on: nil).order(:due_on, :created_at).first
  end

  def pending_steps
    dispute_steps.pending.order(:due_on, :created_at)
  end

  def due_steps
    pending_steps.where("due_on <= ?", Date.current + organization.settings_resolver.dispute_step_warning_days.days)
  end

  def can_queue_step_reminder?
    organization.settings_resolver.email_ready? && due_steps.exists?
  end

  def queue_step_reminder!(requested_by:)
    ensure_email_ready!
    ensure_due_steps!

    DisputeStepReminderJob.perform_later(organization_id, id, requested_by.id)
  end

  def send_due_step_reminders_now!
    sent_count = 0
    failed_count = 0

    due_steps.find_each do |step|
      step_sent_count = 0

      reminder_recipients.each do |recipient_email|
        StatutoryMailer.with(
          organization:,
          dispute: self,
          dispute_step: step,
          recipient_email:
        ).dispute_step_reminder.deliver_now
        sent_count += 1
        step_sent_count += 1
      rescue StandardError => error
        failed_count += 1
        SystemError.capture!(
          error:,
          module_name: "statutory.dispute_step_reminder",
          severity: "error",
          organization:,
          source: self,
          context: { dispute_step_id: step.id, recipient_email: }
        )
      end

      step.update!(last_reminder_sent_at: Time.current) if step_sent_count.positive?
    end

    update!(last_reminder_sent_at: Time.current) if sent_count.positive?
    raise ReminderDeliveryFailure, "One or more dispute step reminder deliveries failed." if failed_count.positive?

    sent_count
  end

  def reminder_recipients
    [
      created_by.email,
      dispute_parties.filter_map(&:email_address),
      organization.statutory_notice_recipients
    ].flatten.compact_blank.uniq
  end

  private
    def default_status
      self.status ||= "draft"
    end

    def default_opened_at
      self.opened_at ||= Time.current
    end

    def ensure_email_ready!
      return if organization.settings_resolver.email_ready?

      errors.add(:base, "Email delivery is not configured for this environment. Update the sender details or SMTP settings first.")
      raise ActiveRecord::RecordInvalid, self
    end

    def ensure_due_steps!
      return if due_steps.exists?

      errors.add(:base, "There are no due dispute steps that need a reminder right now.")
      raise ActiveRecord::RecordInvalid, self
    end

    def created_by_belongs_to_same_organization
      return if created_by.blank? || created_by.organization_id == organization_id

      errors.add(:created_by, I18n.t("errors.messages.same_organisation"))
    end

    def source_belongs_to_same_organization
      return if source.blank?
      return if source.respond_to?(:organization_id) && source.organization_id == organization_id

      errors.add(:source, I18n.t("errors.messages.same_organisation"))
    end
end
