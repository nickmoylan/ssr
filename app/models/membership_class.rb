class MembershipClass < ApplicationRecord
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
