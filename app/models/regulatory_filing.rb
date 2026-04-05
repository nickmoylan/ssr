class RegulatoryFiling < ApplicationRecord
  FILING_TYPES = %w[incorporated_societies_return charities_return financial_statements other].freeze
  STATUSES = %w[upcoming due overdue in_progress submitted accepted needs_attention].freeze

  belongs_to :organization

  has_one :financial_statement_record, dependent: :destroy
  has_one :annual_return_record, dependent: :destroy
  has_many :document_links, as: :linkable, dependent: :destroy
  has_many :documents, through: :document_links

  validates :filing_type, :period_start, :period_end, :due_on, :status, presence: true
  validates :filing_type, inclusion: { in: FILING_TYPES }
  validates :status, inclusion: { in: STATUSES }
  validate :period_end_after_start

  scope :reverse_chronologically, -> { order(due_on: :asc, created_at: :desc) }
  scope :with_status, ->(status) { status.present? ? where(status:) : all }
  scope :with_filing_type, ->(filing_type) { filing_type.present? ? where(filing_type:) : all }
  scope :searching, ->(query) do
    if query.present?
      where("regulatory_filings.reference_number ILIKE :term OR regulatory_filings.notes ILIKE :term OR regulatory_filings.filing_type ILIKE :term", term: "%#{sanitize_sql_like(query)}%")
    else
      all
    end
  end
  scope :from_date, ->(value) { value.present? ? where("due_on >= ?", value.beginning_of_day.to_date) : all }
  scope :to_date, ->(value) { value.present? ? where("due_on <= ?", value.end_of_day.to_date) : all }

  before_validation :default_status
  before_validation :normalize_status_from_submission

  def self.filtered(params)
    reverse_chronologically
      .with_status(params[:status])
      .with_filing_type(params[:filing_type])
      .searching(params[:query])
      .from_date(SystemError.parse_date(params[:from]))
      .to_date(SystemError.parse_date(params[:to]))
  end

  def due_state
    return "accepted" if status == "accepted"
    return "submitted" if submitted_on.present? || status == "submitted"
    return "needs_attention" if status == "needs_attention"
    return "in_progress" if status == "in_progress"
    return "overdue" if due_on < Date.current
    return "due" if due_on <= Date.current + organization.settings_resolver.filing_warning_threshold_days.days

    "upcoming"
  end

  def attention_required?
    due_state.in?(%w[due overdue needs_attention])
  end

  def queue_reminder!(requested_by:)
    ensure_email_ready!
    ensure_reminder_needed!

    FilingReminderJob.perform_later(organization_id, id, requested_by.id)
  end

  def send_reminder_now!
    sent_count = 0
    failed_count = 0

    organization.statutory_notice_recipients.each do |recipient_email|
      StatutoryMailer.with(
        organization:,
        regulatory_filing: self,
        recipient_email:
      ).filing_reminder.deliver_now
      sent_count += 1
    rescue StandardError => error
      failed_count += 1
      SystemError.capture!(
        error:,
        module_name: "statutory.filing_reminder",
        severity: "error",
        organization:,
        source: self,
        context: { recipient_email: }
      )
    end

    update!(last_reminder_sent_at: Time.current) if sent_count.positive?
    raise ReminderDeliveryFailure, "One or more filing reminder deliveries failed." if failed_count.positive?

    sent_count
  end

  private
    def default_status
      self.status ||= "upcoming"
    end

    def normalize_status_from_submission
      return unless submitted_on.present?
      return unless status.blank? || status.in?(%w[upcoming due overdue in_progress])

      self.status = "submitted"
    end

    def ensure_email_ready!
      return if organization.settings_resolver.email_ready?

      errors.add(:base, "Email delivery is not configured for this environment. Update the sender details or SMTP settings first.")
      raise ActiveRecord::RecordInvalid, self
    end

    def ensure_reminder_needed!
      return if attention_required?

      errors.add(:base, "This filing is not due for a reminder right now.")
      raise ActiveRecord::RecordInvalid, self
    end

    def period_end_after_start
      return if period_start.blank? || period_end.blank?
      return if period_end >= period_start

      errors.add(:period_end, "must be on or after the period start")
    end
end
