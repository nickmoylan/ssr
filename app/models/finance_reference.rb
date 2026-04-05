class FinanceReference < ApplicationRecord
  belongs_to :organization

  validates :reference_type, :external_id, :label, presence: true
  validates :external_id, uniqueness: { scope: [ :organization_id, :reference_type ] }

  scope :alphabetically, -> { order(:reference_type, :label) }
end
