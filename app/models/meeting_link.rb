class MeetingLink < ApplicationRecord
  belongs_to :organization
  belongs_to :linkable, polymorphic: true
  belongs_to :created_by, class_name: "Member"

  PROVIDERS = %w[zoom teams].freeze
  STATUSES = %w[active archived cancelled].freeze
  LINKABLE_TYPES = %w[Meeting].freeze

  validates :provider, :title, :join_url, :status, presence: true
  validates :provider, inclusion: { in: PROVIDERS }
  validates :status, inclusion: { in: STATUSES }
  validates :linkable_type, inclusion: { in: LINKABLE_TYPES }
  validates :linkable_id, uniqueness: { scope: :linkable_type }
  validate :organization_matches_linkable
  validate :creator_belongs_to_same_organisation
  validate :join_url_is_http_url
  validate :host_url_is_http_url

  before_validation :normalize_urls
  before_validation :default_status

  scope :active, -> { where(status: "active") }

  def provider_label
    provider == "teams" ? "Microsoft Teams" : provider.to_s.humanize
  end

  def launch_label
    provider == "teams" ? "Open in Teams" : "Open in Zoom"
  end

  private
    def default_status
      self.status ||= "active"
    end

    def normalize_urls
      self.join_url = join_url.to_s.strip.presence
      self.host_url = host_url.to_s.strip.presence
    end

    def organization_matches_linkable
      return if linkable.blank?

      errors.add(:linkable, I18n.t("errors.messages.same_organisation")) unless linkable.organization_id == organization_id
    end

    def creator_belongs_to_same_organisation
      return if created_by.blank?

      errors.add(:created_by, I18n.t("errors.messages.same_organisation")) unless created_by.organization_id == organization_id
    end

    def join_url_is_http_url
      return if join_url.blank?

      errors.add(:join_url, "must be a full http or https URL") unless valid_web_url?(join_url)
    end

    def host_url_is_http_url
      return if host_url.blank?

      errors.add(:host_url, "must be a full http or https URL") unless valid_web_url?(host_url)
    end

    def valid_web_url?(value)
      uri = URI.parse(value)
      uri.is_a?(URI::HTTP) && uri.host.present?
    rescue URI::InvalidURIError
      false
    end
end
