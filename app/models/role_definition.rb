class RoleDefinition < ApplicationRecord
  DEFAULTS = [
    {
      name: "Chair",
      code: "chair",
      canonical_kind: "chair",
      category: "governance",
      description: "Primary governance chair role.",
      officer_role: true,
      elected: true,
      appointable: true,
      sort_order: 10
    },
    {
      name: "Secretary",
      code: "secretary",
      canonical_kind: "secretary",
      category: "governance",
      description: "Primary governance secretary role.",
      officer_role: true,
      elected: true,
      appointable: true,
      sort_order: 20
    },
    {
      name: "Treasurer",
      code: "treasurer",
      canonical_kind: "treasurer",
      category: "governance",
      description: "Primary governance treasurer role.",
      officer_role: true,
      elected: true,
      appointable: true,
      sort_order: 30
    },
    {
      name: "Committee Member",
      code: "committee_member",
      canonical_kind: "committee_member",
      category: "governance",
      description: "General governance assignment role.",
      officer_role: false,
      elected: false,
      appointable: true,
      sort_order: 40
    },
    {
      name: "Administrator",
      code: "administrator",
      canonical_kind: "administrator",
      category: "administration",
      description: "Administrative coordination role.",
      officer_role: false,
      elected: false,
      appointable: true,
      sort_order: 50
    }
  ].freeze

  belongs_to :organization

  has_many :role_assignments, dependent: :restrict_with_exception
  has_many :members, through: :role_assignments
  has_many :officer_appointments, dependent: :restrict_with_exception

  CANONICAL_KINDS = %w[
    chair
    deputy_chair
    secretary
    treasurer
    committee_member
    operations_manager
    volunteer_coordinator
    contact_person
    administrator
  ].freeze
  CATEGORIES = %w[governance operations communications administration local].freeze

  validates :name, :code, :category, presence: true
  validates :name, :code, uniqueness: { scope: :organization_id }
  validates :canonical_kind, inclusion: { in: CANONICAL_KINDS }, allow_blank: true
  validates :category, inclusion: { in: CATEGORIES }

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:sort_order, :name) }
  scope :officer_roles, -> { where(officer_role: true) }
  scope :assignment_roles, -> { where(officer_role: false) }

  before_validation :default_attributes
  before_validation :normalize_code

  def self.ensure_defaults_for!(organization)
    DEFAULTS.each do |attributes|
      role_definition = organization.role_definitions.find_or_initialize_by(code: attributes.fetch(:code))
      role_definition.assign_attributes(attributes)
      role_definition.save!
    end
  end

  private
    def default_attributes
      self.active = true if active.nil?
      self.officer_role = false if officer_role.nil?
      self.sort_order ||= 0
      self.appointable = true if appointable.nil?
      self.elected = false if elected.nil?
    end

    def normalize_code
      self.code = code.presence || name.to_s.parameterize(separator: "_")
    end
end
