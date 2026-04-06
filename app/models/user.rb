class User < ApplicationRecord
  has_secure_password

  has_many :organization_memberships, dependent: :destroy
  has_many :organizations, through: :organization_memberships
  has_many :members, through: :organization_memberships, source: :member

  validates :email, :name, presence: true
  validates :email, uniqueness: { case_sensitive: false }, format: { with: URI::MailTo::EMAIL_REGEXP }

  scope :active, -> { where(active: true) }

  before_validation :normalize_email

  def active_memberships
    organization_memberships.active.accepted.with_active_member.includes(:organization, :member)
  end

  def membership_for(organization)
    active_memberships.find { |membership| membership.organization_id == organization.id }
  end

  private
    def normalize_email
      self.email = email.to_s.downcase.strip
    end
end
