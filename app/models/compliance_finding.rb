class ComplianceFinding < ApplicationRecord
  STATUSES = %w[aligned partial unclear gap].freeze

  belongs_to :organization
  belongs_to :compliance_requirement
  belongs_to :constitution_clause, optional: true
  belongs_to :source, polymorphic: true, optional: true

  has_one :compliance_action, dependent: :destroy
  has_one :action_item, through: :compliance_action
  has_many :document_links, as: :linkable, dependent: :destroy
  has_many :documents, through: :document_links

  validates :status, :summary, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :compliance_requirement_id, uniqueness: { scope: :organization_id }
  validate :clause_belongs_to_same_organization

  scope :ordered, -> { includes(:compliance_requirement, :constitution_clause).joins(:compliance_requirement).order("compliance_requirements.sort_order ASC, compliance_requirements.title ASC") }
  scope :with_status, ->(value) { value.present? ? where(status: value) : all }

  def self.refresh_for!(organization)
    ComplianceFinding::Generator.new(organization).refresh!
  end

  private
    def clause_belongs_to_same_organization
      return if constitution_clause.blank?
      return if constitution_clause.organization == organization

      errors.add(:constitution_clause, I18n.t("errors.messages.same_organisation"))
    end
end
