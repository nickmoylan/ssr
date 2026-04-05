class BrandingSetting < ApplicationRecord
  belongs_to :organization

  validates :publication_label, presence: true
end
