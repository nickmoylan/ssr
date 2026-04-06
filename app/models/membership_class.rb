class MembershipClass < ApplicationRecord
  DEFAULTS = [
    {
      name: "Full Member",
      code: "full_member",
      description: "Voting member with full governance rights.",
      sort_order: 10,
      voting_rights: true,
      eligible_for_office: true,
      receives_publications: true,
      system_default: true
    },
    {
      name: "Volunteer Member",
      code: "volunteer_member",
      description: "Standard participating member without default voting rights.",
      sort_order: 20,
      voting_rights: false,
      eligible_for_office: false,
      receives_publications: true,
      system_default: false
    }
  ].freeze

  belongs_to :organization

  has_many :memberships, dependent: :restrict_with_exception
  has_many :members, through: :memberships

  validates :name, :code, presence: true
  validates :name, :code, uniqueness: { scope: :organization_id }

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:sort_order, :name) }

  before_validation :default_attributes
  before_validation :normalize_code
  after_save :clear_other_defaults, if: :system_default?

  def self.ensure_defaults_for!(organization)
    DEFAULTS.each do |attributes|
      membership_class = organization.membership_classes.find_or_initialize_by(code: attributes.fetch(:code))
      membership_class.assign_attributes(attributes)
      membership_class.save!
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

    def clear_other_defaults
      self.class.where(organization_id:, system_default: true).where.not(id:).update_all(system_default: false)
    end
end
