class ComplianceAction < ApplicationRecord
  belongs_to :organization
  belongs_to :compliance_finding
  belongs_to :action_item

  validates :action_item_id, uniqueness: { scope: :compliance_finding_id }
  validate :records_belong_to_same_organization

  private
    def records_belong_to_same_organization
      errors.add(:compliance_finding, I18n.t("errors.messages.same_organisation")) if compliance_finding && compliance_finding.organization_id != organization_id
      errors.add(:action_item, I18n.t("errors.messages.same_organisation")) if action_item && action_item.organization_id != organization_id
    end
end
