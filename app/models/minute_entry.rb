class MinuteEntry < ApplicationRecord
  SECTION_TYPES = %w[discussion decision action].freeze

  belongs_to :organization
  belongs_to :meeting
  belongs_to :decision, optional: true
  belongs_to :action_item, optional: true

  validates :content, :position, :section_type, presence: true
  validates :position, numericality: { greater_than_or_equal_to: 0 }
  validates :section_type, inclusion: { in: SECTION_TYPES }
  validate :belongs_to_same_organization

  scope :ordered, -> { order(:position, :created_at) }
  scope :for_section, ->(section_type) { where(section_type:) }

  private
    def belongs_to_same_organization
      errors.add(:meeting, I18n.t("errors.messages.same_organisation")) unless meeting.organization_id == organization_id
      errors.add(:decision, I18n.t("errors.messages.same_organisation")) if decision && decision.organization_id != organization_id
      errors.add(:action_item, I18n.t("errors.messages.same_organisation")) if action_item && action_item.organization_id != organization_id
    end
end
