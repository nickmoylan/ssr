class RoleDefinition < ApplicationRecord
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
