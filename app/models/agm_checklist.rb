class AgmChecklist < ApplicationRecord
  belongs_to :meeting

  delegate :organization, to: :meeting

  validates :meeting_id, uniqueness: true
end
