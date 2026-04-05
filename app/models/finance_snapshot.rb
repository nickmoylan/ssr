class FinanceSnapshot < ApplicationRecord
  belongs_to :organization

  validates :snapshot_type, :as_of_date, :fetched_at, presence: true
  validates :snapshot_type, uniqueness: { scope: [ :organization_id, :as_of_date ] }

  scope :latest, -> { order(as_of_date: :desc, fetched_at: :desc) }
end
