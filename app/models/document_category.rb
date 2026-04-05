class DocumentCategory < ApplicationRecord
  DEFAULTS = [
    { name: "Governance", code: "governance", description: "Meetings, decisions, and officer records.", sort_order: 10 },
    { name: "Compliance", code: "compliance", description: "Constitution, policies, and compliance evidence.", sort_order: 20 },
    { name: "Operations", code: "operations", description: "Event briefs, rosters, and running-day records.", sort_order: 30 },
    { name: "Communications", code: "communications", description: "Member notices and outward communications.", sort_order: 40 },
    { name: "People", code: "people", description: "Member-related records and internal forms.", sort_order: 50 },
    { name: "Finance", code: "finance", description: "Reports and finance coordination records.", sort_order: 60 },
    { name: "General", code: "general", description: "Everything else that still belongs in the central record.", sort_order: 70 }
  ].freeze

  belongs_to :organization

  has_many :documents, dependent: :restrict_with_error

  validates :name, :code, presence: true
  validates :code, uniqueness: { scope: :organization_id }

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:sort_order, :name) }

  def self.ensure_defaults_for!(organization)
    DEFAULTS.each do |attributes|
      record = organization.document_categories.find_or_initialize_by(code: attributes[:code])
      record.update!(attributes.merge(active: true))
    end
  end
end
