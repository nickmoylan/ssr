class Notification < ApplicationRecord
  TYPES = %w[
    meeting_captured
    transcript_ready
    transcript_failed
    action_assigned
    approvals_required
    transcript_review_reminder
    minutes_approval_reminder
    overdue_action_reminder
  ].freeze

  belongs_to :organization
  belongs_to :user, class_name: "Member"
  belongs_to :source, polymorphic: true, optional: true

  validates :notification_type, :message, presence: true
  validates :notification_type, inclusion: { in: TYPES }
  validate :same_organization_records

  scope :latest, -> { order(created_at: :desc) }
  scope :unread, -> { where(read_at: nil) }
  scope :for_user, ->(user) { where(user:) }

  def self.publish!(organization:, users:, notification_type:, message:, source: nil, metadata: {})
    Array(users).compact.uniq.each do |user|
      next if user.organization_id != organization.id
      next if organization.notifications.unread.exists?(user:, notification_type:, source:, message:)

      organization.notifications.create!(
        user:,
        notification_type:,
        message:,
        source:,
        metadata_json: metadata
      )
    end
  end

  def mark_read!
    update!(read_at: Time.current)
  end

  private
    def same_organization_records
      errors.add(:user, I18n.t("errors.messages.same_organisation")) if user && user.organization_id != organization_id
      errors.add(:source, I18n.t("errors.messages.same_organisation")) if source && source.respond_to?(:organization_id) && source.organization_id != organization_id
    end
end
