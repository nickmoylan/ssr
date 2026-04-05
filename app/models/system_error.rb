require "digest"

class SystemError < ApplicationRecord
  belongs_to :organization, optional: true
  belongs_to :source, polymorphic: true, optional: true

  SEVERITIES = %w[info warning error critical].freeze
  STATUSES = %w[open acknowledged resolved ignored].freeze

  validates :environment, :severity, :module_name, :error_class, :message, :fingerprint, :status, presence: true
  validates :severity, inclusion: { in: SEVERITIES }
  validates :status, inclusion: { in: STATUSES }

  scope :latest, -> { order(last_seen_at: :desc, created_at: :desc) }
  scope :with_status, ->(value) { value.present? ? where(status: value) : all }
  scope :with_severity, ->(value) { value.present? ? where(severity: value) : all }
  scope :with_module_name, ->(value) { value.present? ? where(module_name: value) : all }
  scope :searching, ->(term) do
    if term.present?
      where("message ILIKE :term OR error_class ILIKE :term OR module_name ILIKE :term", term: "%#{term}%")
    else
      all
    end
  end
  scope :from_date, ->(value) do
    parsed = parse_date(value)
    parsed ? where("last_seen_at >= ?", parsed.beginning_of_day) : all
  end
  scope :to_date, ->(value) do
    parsed = parse_date(value)
    parsed ? where("last_seen_at <= ?", parsed.end_of_day) : all
  end
  scope :for_organization, ->(organization_id) { organization_id.present? ? where(organization_id:) : all }

  def self.capture!(error:, module_name:, severity: "error", organization: nil, source: nil, context: {})
    excerpt = Array(error.backtrace).first(8)&.join("\n")
    message = error.message.to_s.truncate(500)
    fingerprint = fingerprint_for(
      error_class: error.class.name,
      message:,
      module_name:,
      organization_id: organization&.id,
      source_type: source&.class&.name,
      source_id: source&.id
    )

    record = find_or_initialize_by(fingerprint:)
    timestamp = Time.current

    record.assign_attributes(
      organization:,
      source:,
      environment: Rails.env,
      severity:,
      module_name:,
      error_class: error.class.name,
      message:,
      backtrace_excerpt: excerpt,
      context_json: context,
      status: record.status.presence || "open",
      first_seen_at: record.first_seen_at || timestamp,
      last_seen_at: timestamp,
      occurrences_count: record.new_record? ? 1 : record.occurrences_count + 1
    )
    record.save!
    record
  end

  def self.fingerprint_for(error_class:, message:, module_name:, organization_id:, source_type:, source_id:)
    Digest::SHA256.hexdigest([ error_class, message, module_name, organization_id, source_type, source_id ].join(":"))
  end

  def self.parse_date(value)
    return if value.blank?

    value.to_date
  rescue Date::Error, ArgumentError
    nil
  end
end
