class MeetingAttendance < ApplicationRecord
  belongs_to :organization
  belongs_to :meeting
  belongs_to :member
  belongs_to :proxy_for_member, class_name: "Member", optional: true

  validates :member_id, uniqueness: { scope: :meeting_id }
  validates :proxy_for_member_id, uniqueness: {
    scope: :meeting_id,
    allow_nil: true,
    message: "has already been recorded for this meeting"
  }
  validate :records_belong_to_same_organization
  validate :member_and_proxy_cannot_match
  validate :proxy_member_cannot_also_be_present

  scope :present_only, -> { where(present: true) }
  scope :ordered, -> { includes(:member, :proxy_for_member).joins(:member).order("members.last_name ASC, members.first_name ASC") }

  def proxy?
    proxy_for_member.present?
  end

  def representation_label
    return member.name unless proxy?

    "#{member.name} holding proxy for #{proxy_for_member.name}"
  end

  private
    def records_belong_to_same_organization
      errors.add(:meeting, I18n.t("errors.messages.same_organisation")) if meeting && meeting.organization_id != organization_id
      errors.add(:member, I18n.t("errors.messages.same_organisation")) if member && member.organization_id != organization_id
      errors.add(:proxy_for_member, I18n.t("errors.messages.same_organisation")) if proxy_for_member && proxy_for_member.organization_id != organization_id
    end

    def member_and_proxy_cannot_match
      return if proxy_for_member_id.blank? || proxy_for_member_id != member_id

      errors.add(:proxy_for_member, "cannot match the attending member")
    end

    def proxy_member_cannot_also_be_present
      return if proxy_for_member_id.blank? || meeting.blank?

      existing_present_attendance = meeting.meeting_attendances
        .present_only
        .where(member_id: proxy_for_member_id)
        .where.not(id:)
        .exists?

      return unless existing_present_attendance

      errors.add(:proxy_for_member, "is already recorded as present for this meeting")
    end
end
