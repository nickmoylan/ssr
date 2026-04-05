class MeetingTranscript < ApplicationRecord
  STATUSES = %w[pending processing completed failed].freeze

  belongs_to :organization
  belongs_to :capture_session
  belongs_to :meeting_recording

  validates :status, inclusion: { in: STATUSES }
  validates :content, presence: true, if: :completed?
  validate :same_organization_records

  scope :completed, -> { where(status: "completed") }

  def completed?
    status == "completed"
  end

  def failed?
    status == "failed"
  end

  def retry!
    update!(status: "pending", error_message: nil, retry_count: retry_count + 1)
    MeetingTranscriptionJob.perform_later(organization.id, id)
  end

  private
    def same_organization_records
      errors.add(:capture_session, I18n.t("errors.messages.same_organisation")) if capture_session && capture_session.organization_id != organization_id
      errors.add(:meeting_recording, I18n.t("errors.messages.same_organisation")) if meeting_recording && meeting_recording.organization_id != organization_id
    end
end
