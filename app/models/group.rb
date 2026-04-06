class Group < ApplicationRecord
  DEFAULTS = [
    {
      name: "Governance",
      code: "governance",
      kind: "committee",
      subcommittee: false,
      sort_order: 10,
      description: "Primary governance and committee work."
    },
    {
      name: "Operations",
      code: "operations",
      kind: "operations",
      subcommittee: false,
      sort_order: 20,
      description: "Day-to-day operations and delivery work."
    }
  ].freeze

  belongs_to :organization

  has_many :group_memberships, dependent: :destroy
  has_many :members, through: :group_memberships
  has_many :meetings, dependent: :nullify
  has_many :decisions, dependent: :nullify
  has_many :action_items, dependent: :nullify
  has_many :operational_events, dependent: :nullify

  validates :name, :code, :kind, presence: true
  validates :name, :code, uniqueness: { scope: :organization_id }

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:sort_order, :name) }
  scope :alphabetically, -> { order(:name) }
  scope :subcommittees, -> { where(subcommittee: true) }

  before_validation :default_active
  before_validation :normalize_code

  def self.ensure_defaults_for!(organization)
    DEFAULTS.each do |attributes|
      group = organization.groups.find_or_initialize_by(code: attributes.fetch(:code))
      group.assign_attributes(attributes)
      group.save!
    end
  end

  private
    def default_active
      self.active = true if active.nil?
      self.subcommittee = false if subcommittee.nil?
      self.sort_order ||= 0
      self.kind ||= "working_group"
    end

    def normalize_code
      self.code = code.presence || name.to_s.parameterize(separator: "_")
    end
end
