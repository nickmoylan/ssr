class DocumentSetting < ApplicationRecord
  VISIBILITIES = %w[committee_only members public].freeze

  belongs_to :organization

  validates :default_visibility, inclusion: { in: VISIBILITIES }
end
