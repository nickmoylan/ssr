class MeetingRecording < ApplicationRecord
  STATUSES = %w[saved failed].freeze
  SOURCE_KINDS = %w[recorded uploaded].freeze

  belongs_to :organization
  belongs_to :capture_session
  belongs_to :uploaded_by, class_name: "Member"

  has_one_attached :audio
  has_many :meeting_transcripts, dependent: :destroy

  validates :status, inclusion: { in: STATUSES }
  validates :source_kind, inclusion: { in: SOURCE_KINDS }
  validate :audio_attached
  validate :same_organization_records

  before_validation :default_attributes

  scope :latest, -> { order(recorded_at: :desc, created_at: :desc) }

  def queue_transcription!
    transcript = meeting_transcripts.create!(
      organization:,
      capture_session:,
      status: "pending",
      provider_name: organization.settings_resolver.ai_provider_name
    )

    MeetingTranscriptionJob.perform_later(organization.id, transcript.id)
    transcript
  end

  private
    def default_attributes
      self.status ||= "saved"
      self.source_kind ||= "uploaded"
      self.recorded_at ||= Time.current
      self.uploaded_at ||= Time.current
    end

    def audio_attached
      errors.add(:audio, "must be attached") unless audio.attached?
    end

    def same_organization_records
      errors.add(:capture_session, I18n.t("errors.messages.same_organisation")) if capture_session && capture_session.organization_id != organization_id
      errors.add(:uploaded_by, I18n.t("errors.messages.same_organisation")) if uploaded_by && uploaded_by.organization_id != organization_id
    end
end
