class IntegrationSetting < ApplicationRecord
  belongs_to :organization

  PROVIDER_STATUSES = %w[not_configured disconnected connected].freeze
  MEETING_PROVIDERS = %w[zoom teams].freeze

  validates :xero_status, :zoom_status, :teams_status, inclusion: { in: PROVIDER_STATUSES }
  validates :default_meeting_provider, inclusion: { in: MEETING_PROVIDERS }
end
