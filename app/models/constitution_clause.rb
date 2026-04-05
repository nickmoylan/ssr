class ConstitutionClause < ApplicationRecord
  belongs_to :constitution_document

  has_many :clause_mappings, dependent: :destroy
  has_many :compliance_requirements, through: :clause_mappings
  has_many :compliance_findings, dependent: :nullify

  validates :clause_number, :body, presence: true
  validates :clause_number, uniqueness: { scope: :constitution_document_id }

  scope :ordered, -> { order(:position, :clause_number) }

  delegate :organization, :organization_id, to: :constitution_document
end
