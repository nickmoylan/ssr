class DocumentType < ApplicationRecord
  DEFAULTS = [
    { name: "Constitution", code: "constitution", description: "Constitution and rules documents.", system_default: false, sort_order: 10 },
    { name: "Policy", code: "policy", description: "Policies and internal standards.", system_default: false, sort_order: 20 },
    { name: "Annual Report", code: "annual_report", description: "Annual reports prepared for an AGM or annual review.", system_default: false, sort_order: 30 },
    { name: "AGM Minutes", code: "agm_minutes", description: "Annual general meeting minutes.", system_default: false, sort_order: 40 },
    { name: "Committee Minutes", code: "committee_minutes", description: "Routine committee minutes.", system_default: false, sort_order: 50 },
    { name: "Financial Report", code: "financial_report", description: "Financial statements and reporting packs.", system_default: false, sort_order: 60 },
    { name: "Correspondence", code: "correspondence", description: "Letters and formal correspondence.", system_default: false, sort_order: 70 },
    { name: "General", code: "general", description: "General shared organisation documents.", system_default: true, sort_order: 80 }
  ].freeze

  belongs_to :organization

  has_many :documents, dependent: :restrict_with_error

  validates :name, :code, presence: true
  validates :code, uniqueness: { scope: :organization_id }

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:sort_order, :name) }

  def self.ensure_defaults_for!(organization)
    DEFAULTS.each do |attributes|
      record = organization.document_types.find_or_initialize_by(code: attributes[:code])
      record.update!(attributes.merge(active: true))
    end
  end
end
