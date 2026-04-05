class ComplianceFramework < ApplicationRecord
  has_many :compliance_requirements, foreign_key: :framework_id, dependent: :destroy

  validates :slug, :name, :version, :jurisdiction, presence: true
  validates :slug, uniqueness: true

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:name, :version) }

  def self.enabled_for(organization)
    slugs = []
    slugs << "incorporated_societies_nz" if organization.compliance_setting&.incorporated_societies_pack_enabled?
    slugs << "charities_services_nz" if organization.compliance_setting&.charities_pack_enabled?

    active.where(slug: slugs)
  end
end
