class OperationalRequirement < ApplicationRecord
  belongs_to :operational_event
  belongs_to :operational_role_definition

  validates :required_count, numericality: { greater_than: 0 }
  validates :operational_role_definition_id, uniqueness: { scope: :operational_event_id }
  validate :role_belongs_to_same_organisation

  scope :ordered, -> do
    joins(:operational_role_definition)
      .includes(:operational_role_definition)
      .order("operational_role_definitions.sort_order ASC", "operational_role_definitions.name ASC")
  end

  def filled_count
    operational_event.roster_assignments
      .covering
      .where(operational_role_definition_id:)
      .count
  end

  def missing_count
    [ required_count - filled_count, 0 ].max
  end

  private
    def role_belongs_to_same_organisation
      return if operational_role_definition.blank? || operational_event.blank?

      errors.add(:operational_role_definition, I18n.t("errors.messages.same_organisation")) unless operational_role_definition.organization_id == operational_event.organization_id
    end
end
