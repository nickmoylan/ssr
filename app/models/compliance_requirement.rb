class ComplianceRequirement < ApplicationRecord
  SEVERITIES = %w[low medium high critical].freeze
  EVIDENCE_TYPES = %w[constitution_clause governance_role meeting_record system_record].freeze

  belongs_to :framework, class_name: "ComplianceFramework"

  has_many :clause_mappings, dependent: :destroy
  has_many :constitution_clauses, through: :clause_mappings
  has_many :compliance_findings, dependent: :destroy

  validates :code, :title, :description, :category, :severity, :evidence_type, presence: true
  validates :code, uniqueness: { scope: :framework_id }
  validates :severity, inclusion: { in: SEVERITIES }
  validates :evidence_type, inclusion: { in: EVIDENCE_TYPES }

  scope :active, -> { where(active: true) }
  scope :ordered, -> { joins(:framework).order("compliance_frameworks.name ASC, compliance_requirements.sort_order ASC, compliance_requirements.title ASC") }

  def self.for_organization(organization)
    active.where(framework: ComplianceFramework.enabled_for(organization)).ordered
  end
end
