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
    context_type.constantize.find(context_id)
  end

  def accept!
    update!(accepted: true, accepted_at: Time.current)
  end

  private
    def user_belongs_to_same_organization
      return if user.blank?
      return if user.organization_id == organization_id

      errors.add(:user, I18n.t("errors.messages.same_organisation"))
    end
end
