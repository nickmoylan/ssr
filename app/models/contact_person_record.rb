class ContactPersonRecord < ApplicationRecord
  belongs_to :organization
  belongs_to :member, optional: true
  belongs_to :created_by, class_name: "Member", optional: true

  validates :full_name, :email, :effective_on, presence: true
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }
  validate :member_belongs_to_same_organization
  validate :created_by_belongs_to_same_organization
  validate :ended_on_after_effective_on
  validate :does_not_overlap_future_records

  scope :current, -> { where("ended_on IS NULL OR ended_on >= ?", Date.current).order(effective_on: :desc, created_at: :desc) }
  scope :reverse_chronologically, -> { order(effective_on: :desc, created_at: :desc) }

  before_validation :copy_member_details
  before_save :close_previous_overlapping_records

  private
    def copy_member_details
      return unless member.present?

      self.full_name = member.name if full_name.blank?
      self.email = member.email if email.blank?
      self.phone = member.phone if phone.blank?
    end

    def close_previous_overlapping_records
      return if organization.blank? || effective_on.blank?

      organization.contact_person_records.where.not(id: id).where("effective_on < ?", effective_on).find_each do |record|
        next unless overlaps?(record)

        next unless record.ended_on.blank? || record.ended_on >= effective_on
        record.update!(ended_on: effective_on - 1.day)
      end
    end

    def member_belongs_to_same_organization
      return if member.blank? || member.organization_id == organization_id

      errors.add(:member, I18n.t("errors.messages.same_organisation"))
    end

    def created_by_belongs_to_same_organization
      return if created_by.blank? || created_by.organization_id == organization_id

      errors.add(:created_by, I18n.t("errors.messages.same_organisation"))
    end

    def ended_on_after_effective_on
      return if ended_on.blank? || effective_on.blank?
      return if ended_on >= effective_on

      errors.add(:ended_on, "must be on or after the effective date")
    end

    def does_not_overlap_future_records
      return if organization.blank? || effective_on.blank?

      overlap = organization.contact_person_records.where.not(id: id).find do |record|
        record.effective_on >= effective_on && overlaps?(record)
      end

      return unless overlap

      errors.add(:base, "This contact person record overlaps with another recorded contact period.")
    end

    def overlaps?(record)
      record_end = record.ended_on || Date.new(9999, 12, 31)
      this_end = ended_on || Date.new(9999, 12, 31)

      record.effective_on <= this_end && effective_on <= record_end
    end
end
