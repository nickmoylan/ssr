class MeetingInput < ApplicationRecord
  INPUT_KINDS = %w[note observation follow_up].freeze

  belongs_to :organization
  belongs_to :capture_session
  belongs_to :captured_by, class_name: "Member"

  validates :content, :captured_at, :position, :input_kind, presence: true
  validates :input_kind, inclusion: { in: INPUT_KINDS }
  validates :position, numericality: { greater_than_or_equal_to: 1 }
  validate :same_organization_records

  before_validation :default_attributes

  scope :latest, -> { order(captured_at: :desc, created_at: :desc) }

  private
    def default_attributes
      self.input_kind ||= "note"
      self.captured_at ||= Time.current
      self.position ||= capture_session.meeting_inputs.maximum(:position).to_i + 1
    end

    def same_organization_records
      errors.add(:capture_session, I18n.t("errors.messages.same_organisation")) if capture_session && capture_session.organization_id != organization_id
      errors.add(:captured_by, I18n.t("errors.messages.same_organisation")) if captured_by && captured_by.organization_id != organization_id
    end
end
