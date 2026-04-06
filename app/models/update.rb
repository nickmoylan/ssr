class Update < ApplicationRecord
  DeliveryReport = Data.define(:sent_count, :failed_count, :pending_count) do
    def failed?
      failed_count.positive?
    end

    def all_failed?
      failed_count.positive? && sent_count.zero?
    end
  end

  belongs_to :organization
  belongs_to :communication_template, optional: true
  belongs_to :publisher, class_name: "Member", optional: true

  has_many :update_audiences, dependent: :destroy, foreign_key: :update_id, inverse_of: :publication
  has_many :update_deliveries, dependent: :destroy, foreign_key: :update_id, inverse_of: :publication

  STATUSES = %w[draft published].freeze
  DELIVERY_CHANNELS = %w[none email].freeze

  validates :title, :subject, :body, :status, :delivery_channel, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :delivery_channel, inclusion: { in: DELIVERY_CHANNELS }
  validate :requires_an_explicit_audience

  scope :reverse_chronologically, -> { order(Arel.sql("COALESCE(published_at, created_at) DESC"), created_at: :desc) }
  scope :draft, -> { where(status: "draft") }
  scope :published, -> { where(status: "published") }
  scope :sent_by_email, -> { published.where(delivery_channel: "email") }

  before_validation :default_state

  def audience
    update_audiences.first
  end

  def audience_label
    audience&.label || "Not selected"
  end

  def recipient_members
    return Member.none unless audience

    audience.recipients
  end

  def recipient_count
    recipient_members.count
  end

  def publish!(publisher:, send_email:)
    ensure_email_delivery_configured! if send_email
    ensure_sendable_audience! if send_email

    transaction do
      self.publisher = publisher
      self.status = "published"
      self.delivery_channel = send_email ? "email" : "none"
      self.published_at ||= Time.current
      save!
      update_deliveries.destroy_all unless send_email
    end

    send_email ? deliver_email! : DeliveryReport.new(0, 0, 0)
  end

  def deliver_email!
    recipients = recipient_members
    update_deliveries.destroy_all
    sent_count = 0
    failed_count = 0

    recipients.each do |member|
      delivery = update_deliveries.create!(
        organization:,
        member:,
        email: member.email,
        status: "pending"
      )

      begin
        UpdateMailer.with(update: self, member:, delivery:).publication.deliver_now
        delivery.update!(status: "sent", sent_at: Time.current, error_message: nil)
        sent_count += 1
      rescue StandardError => error
        SystemError.capture!(
          error:,
          module_name: "communications.update_delivery",
          severity: "error",
          organization:,
          source: self,
          context: { member_id: member.id, email: member.email }
        )
        delivery.update!(
          status: "failed",
          sent_at: nil,
          error_message: error.message.truncate(500)
        )
        failed_count += 1
      end
    end

    DeliveryReport.new(sent_count, failed_count, update_deliveries.where(status: "pending").count)
  end

  def can_edit?
    draft?
  end

  def draft?
    status == "draft"
  end

  def published?
    status == "published"
  end

  def sent_delivery_count
    update_deliveries.count { |delivery| delivery.status == "sent" }
  end

  def failed_delivery_count
    update_deliveries.count { |delivery| delivery.status == "failed" }
  end

  def pending_delivery_count
    update_deliveries.count { |delivery| delivery.status == "pending" }
  end

  private
    def ensure_email_delivery_configured!
      return if organization.settings_resolver.email_ready?

      errors.add(:base, "Email delivery is not configured for this environment. Publish without email or configure SMTP first.")
      raise ActiveRecord::RecordInvalid, self
    end

    def ensure_sendable_audience!
      return if recipient_members.exists?

      errors.add(:base, "Selected audience has no active members to receive this update.")
      raise ActiveRecord::RecordInvalid, self
    end

    def default_state
      self.status ||= "draft"
      self.delivery_channel ||= "none"
    end

    def requires_an_explicit_audience
      return if update_audiences.reject(&:marked_for_destruction?).any?

      errors.add(:base, "Select an audience before saving this update.")
    end
end
