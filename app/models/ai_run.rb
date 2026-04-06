class AiRun < ApplicationRecord
  ASSISTANTS = %w[
    decision_extractor
    action_extractor
    update_writer
    compliance_analyzer
    constitution_mapper
    document_summarizer
    governance_gap_analyzer
    meeting_reconstructor
  ].freeze

  belongs_to :organization
  belongs_to :user, class_name: "Member"

  validates :assistant_name, :context_type, :context_id, presence: true
  validates :assistant_name, inclusion: { in: ASSISTANTS }
  validate :user_belongs_to_same_organization

  scope :latest, -> { order(created_at: :desc) }

  def context_record
    self.class.find_context!(organization:, context_type:, context_id:)
  end

  def accept!
    update!(accepted: true, accepted_at: Time.current)
  end

  def self.find_context!(organization:, context_type:, context_id:)
    case context_type
    when "Meeting"
      organization.meetings.find(context_id)
    when "ConstitutionDocument"
      organization.constitution_documents.find(context_id)
    when "Organization"
      organization.tap { raise ActiveRecord::RecordNotFound unless organization.id == context_id.to_i }
    when "Document"
      organization.documents.find(context_id)
    when "InformationRequest"
      organization.information_requests.find(context_id)
    when "CaptureSession"
      organization.capture_sessions.find(context_id)
    else
      raise ActiveRecord::RecordNotFound
    end
  end

  private
    def user_belongs_to_same_organization
      return if user.blank?
      return if user.organization_id == organization_id

      errors.add(:user, I18n.t("errors.messages.same_organisation"))
    end
end
