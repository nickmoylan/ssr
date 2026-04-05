class OperationalRoleDefinition < ApplicationRecord
  DEFAULTS = [
    {
      name: "Duty coordinator",
      code: "duty_coordinator",
      description: "Leads the event and keeps the day moving.",
      sort_order: 10
    },
    {
      name: "Sign-on desk",
      code: "sign_on_desk",
      description: "Welcomes members and records arrivals.",
      sort_order: 20
    },
    {
      name: "Marshal",
      code: "marshal",
      description: "Covers event operations and on-the-ground support.",
      sort_order: 30
    },
    {
      name: "Pack-in crew",
      code: "pack_in_crew",
      description: "Helps close down and pack away the site.",
      sort_order: 40
    }
  ].freeze

  belongs_to :organization

  has_many :operational_requirements, dependent: :restrict_with_exception
  has_many :roster_assignments, dependent: :restrict_with_exception

  validates :name, :code, presence: true
  validates :name, :code, uniqueness: { scope: :organization_id }

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:sort_order, :name) }

  before_validation :default_attributes
  before_validation :normalize_code

  def self.ensure_defaults_for!(organization)
    DEFAULTS.each do |attributes|
      role_definition = organization.operational_role_definitions.find_or_initialize_by(code: attributes[:code])
      role_definition.update!(
        name: attributes[:name],
        description: attributes[:description],
        sort_order: attributes[:sort_order],
        active: true
      )
    end
  end

  private
    def default_attributes
      self.active = true if active.nil?
      self.sort_order ||= 0
    end

    def normalize_code
      self.code = code.presence || name.to_s.parameterize(separator: "_")
    end
end
