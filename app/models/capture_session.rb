class CaptureSession < ApplicationRecord
  STATUSES = %w[draft syncing synced].freeze

  belongs_to :organization
  belongs_to :meeting, optional: true
  belongs_to :created_by, class_name: "Member"

  has_many :meeting_inputs, -> { order(:position, :created_at) }, dependent: :destroy
  has_many :meeting_recordings, dependent: :destroy
  has_many :meeting_transcripts, -> { order(created_at: :desc) }, dependent: :destroy
  has_many :minute_records, dependent: :nullify
  has_many :notifications, as: :source, dependent: :destroy

  validates :title, :status, :started_at, presence: true
  validates :status, inclusion: { in: STATUSES }
  validate :same_organization_records

  before_validation :default_attributes

  scope :latest, -> { order(started_at: :desc, created_at: :desc) }
  scope :owned_by, ->(member) { where(created_by: member) }
  scope :with_status, ->(status) { status.present? ? where(status:) : all }

  def latest_transcript
    meeting_transcripts.first
  end

  def latest_recording
    meeting_recordings.latest.first
  end

  def transcript_status
    latest_transcript&.status || "pending"
  end

  def transcription_ready?
    organization.settings_resolver.transcription_ready?
  end

  def transcription_unavailable_reason
    organization.settings_resolver.transcription_unavailable_reason
  end

  def combined_capture_text
    [
      draft_notes.presence,
      meeting_inputs.map(&:content).join("\n\n").presence,
      meeting_transcripts.completed.map(&:content).join("\n\n").presence
    ].compact_blank.join("\n\n")
  end

  def ready_for_reconstruction?
    combined_capture_text.present?
  end

  def synced?
    status == "synced"
  end

  def sync_complete!
    update!(status: "synced", last_synced_at: Time.current)
  end

  def sync_label
    synced? ? "Synced" : status.humanize
  end

  def title_for_display
    title.presence || meeting&.title || started_at.to_fs(:long)
  end

  def create_manual_transcript!(content:, provider_name: "manual")
    if latest_recording.blank?
      errors.add(:base, "Attach audio before adding a transcript.")
      raise ActiveRecord::RecordInvalid.new(self)
    end

    meeting_transcripts.create!(
      organization:,
      meeting_recording: latest_recording,
      status: "completed",
      provider_name:,
      content: content.to_s.strip,
      transcribed_at: Time.current,
      raw_payload_json: { "text" => content, "provider" => provider_name }
    )
  end

  def record_quick_note!(content:, captured_by:, captured_at: nil)
    return if content.to_s.strip.blank?

    meeting_inputs.create!(
      organization:,
      captured_by:,
      content: content.to_s.strip,
      captured_at: captured_at || ended_at || Time.current
    )
  end

  def attach_audio!(file:, uploaded_by:, source_kind: "uploaded", recorded_at: nil)
    return if file.blank?

    meeting_recordings.create!(
      organization:,
      uploaded_by:,
      source_kind: source_kind.presence || "uploaded",
      recorded_at: recorded_at || ended_at || Time.current,
      audio: file
    )
  end

  private
    def default_attributes
      self.status ||= "draft"
      self.started_at ||= Time.current
      self.title = meeting&.title.presence || "Meeting capture #{started_at&.to_fs(:long)}" if title.blank?
      self.sync_token ||= SecureRandom.hex(12)
    end

    def same_organization_records
      errors.add(:meeting, I18n.t("errors.messages.same_organisation")) if meeting && meeting.organization_id != organization_id
      errors.add(:created_by, I18n.t("errors.messages.same_organisation")) if created_by && created_by.organization_id != organization_id
    end
end
