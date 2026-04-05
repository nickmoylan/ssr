class OfficerAppointment < ApplicationRecord
  STATUSES = %w[pending active ended].freeze
  QUALIFICATION_STATUSES = %w[pending eligible ineligible needs_review].freeze

  belongs_to :organization
  belongs_to :role_definition
  belongs_to :member

  has_many :document_links, as: :linkable, dependent: :destroy
  has_many :documents, through: :document_links

  validates :appointed_on, :term_started_on, :status, :qualification_status, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :qualification_status, inclusion: { in: QUALIFICATION_STATUSES }
  validate :belongs_to_same_organization

  scope :active, -> { where(status: %w[pending active]).where("term_ended_on IS NULL OR term_ended_on >= ?", Date.current) }
  scope :missing_consent, -> { active.where(consent_on: nil) }
  scope :missing_qualification, -> { active.where(qualification_certified_on: nil).or(active.where(qualification_status: %w[pending needs_review ineligible])) }
  scope :compliance_incomplete, -> { missing_consent.or(missing_qualification).distinct }

  before_validation :default_dates
  before_validation :default_statuses

  def consent_recorded?
    consent_on.present?
  end

  def qualification_recorded?
    qualification_certified_on.present? && qualification_status == "eligible"
  end

  def compliance_complete?
    consent_recorded? && qualification_recorded? && disqualification_checked_on.present?
  end

  def compliance_gaps
    gaps = []
    gaps << "Consent missing" unless consent_recorded?
    gaps << "Qualification not certified" unless qualification_certified_on.present?
    gaps << "Eligibility still needs review" unless qualification_status == "eligible"
    gaps << "Disqualification check missing" unless disqualification_checked_on.present?
    gaps
  end

  def end_term!(ended_on: Date.current)
    update!(term_ended_on: ended_on, status: "ended")
  end

  private
    def default_dates
      self.appointed_on ||= Date.current
      self.term_started_on ||= appointed_on || Date.current
    end

    def default_statuses
      self.status ||= "active"
      self.qualification_status ||= "pending"
    end

    def belongs_to_same_organization
      return if role_definition.blank? || member.blank?

      errors.add(:role_definition, I18n.t("errors.messages.same_organisation")) unless role_definition.organization_id == organization_id
      errors.add(:member, I18n.t("errors.messages.same_organisation")) unless member.organization_id == organization_id
    end
end
