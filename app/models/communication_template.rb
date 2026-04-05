class CommunicationTemplate < ApplicationRecord
  belongs_to :organization

  has_many :updates, dependent: :nullify

  KINDS = %w[
    agm_notice
    volunteer_callout
    committee_update
    member_update
    running_day_reminder
    general_update
  ].freeze

  validates :name, :slug, :subject, :body, presence: true
  validates :name, :slug, uniqueness: { scope: :organization_id }
  validates :kind, inclusion: { in: KINDS }, allow_blank: true

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:sort_order, :name) }

  before_validation :normalize_slug

  def apply_to(update)
    update.communication_template ||= self
    update.title = name if update.title.blank?
    update.subject = subject if update.subject.blank?
    update.body = body if update.body.blank?
    update
  end

  private
    def normalize_slug
      self.slug = slug.presence || name.to_s.parameterize
      self.kind = kind.presence || slug.to_s.parameterize(separator: "_")
      self.sort_order ||= 0
      self.active = true if active.nil?
    end
end
