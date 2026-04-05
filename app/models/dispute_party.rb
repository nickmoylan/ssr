class DisputeParty < ApplicationRecord
  ROLE_OPTIONS = %w[complainant respondent witness observer representative].freeze

  belongs_to :dispute
  belongs_to :party, polymorphic: true, optional: true

  validates :role_in_dispute, presence: true, inclusion: { in: ROLE_OPTIONS }
  validate :party_or_contact_details_present
  validate :member_belongs_to_same_organization

  def display_name
    party_label.presence || full_name.presence || "Unnamed party"
  end

  def email_address
    party.try(:email).presence || email.presence
  end

  private
    def party_label
      case party
      when Member
        party.name
      end
    end

    def party_or_contact_details_present
      return if party.present?
      return if full_name.present?

      errors.add(:base, "Choose a member or enter the party details.")
    end

    def member_belongs_to_same_organization
      return unless party.is_a?(Member)
      return if party.organization_id == dispute.organization_id

      errors.add(:party, I18n.t("errors.messages.same_organisation"))
    end
end
