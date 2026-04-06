class AgendaItem < ApplicationRecord
  LINKABLE_TYPES = %w[Decision Document ActionItem].freeze

  belongs_to :meeting
  belongs_to :linked, polymorphic: true, optional: true

  validates :title, :position, presence: true
  validates :position, numericality: { greater_than: 0 }
  validates :linked_type, inclusion: { in: LINKABLE_TYPES }, allow_blank: true
  validate :linked_record_supported
  validate :linked_record_belongs_to_same_organization

  scope :ordered, -> { order(:position, :created_at) }

  def linked_label
    case linked
    when Decision, ActionItem, Document
      linked.title
    else
      "No linked record"
    end
  end

  def visible_linked_label_for(member)
    return "No linked record" if linked.blank?
    return "Restricted document" if linked.is_a?(Document) && !linked.visible_to?(member)

    linked_label
  end

  private
    def linked_record_supported
      return if linked_type.blank? || linked_type.in?(LINKABLE_TYPES)

      errors.add(:linked_type, "is not supported")
    end

    def linked_record_belongs_to_same_organization
      return if linked.blank?

      errors.add(:linked, I18n.t("errors.messages.same_organisation")) if linked.organization_id != meeting.organization_id
    end
end
