class InterestDisclosure < ApplicationRecord
  INTEREST_TYPES = %w[financial personal family employment professional other].freeze

  belongs_to :organization
  belongs_to :member

  has_many :interest_register_entries, dependent: :destroy
  has_many :document_links, as: :linkable, dependent: :destroy
  has_many :documents, through: :document_links

  validates :title, :interest_type, :disclosed_on, presence: true
  validates :interest_type, inclusion: { in: INTEREST_TYPES }
  validate :member_belongs_to_same_organization

  scope :latest, -> { order(disclosed_on: :desc, created_at: :desc) }
  scope :active, -> { where(active: true) }
  scope :with_status, ->(status) do
    case status
    when "active"
      active
    when "inactive"
      where(active: false)
    else
      all
    end
  end
  scope :searching, ->(query) do
    if query.present?
      joins(:member).where(
        "interest_disclosures.title ILIKE :term OR interest_disclosures.description ILIKE :term OR members.first_name ILIKE :term OR members.last_name ILIKE :term",
        term: "%#{sanitize_sql_like(query)}%"
      )
    else
      all
    end
  end

  def active_entries
    interest_register_entries.latest
  end

  private
    def member_belongs_to_same_organization
      return if member.blank? || member.organization_id == organization_id

      errors.add(:member, I18n.t("errors.messages.same_organisation"))
    end
end
