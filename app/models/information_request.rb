class InformationRequest < ApplicationRecord
  STATUSES = %w[submitted responded denied].freeze

  belongs_to :organization
  belongs_to :member

  validates :request_text, :status, presence: true
  validates :status, inclusion: { in: STATUSES }
  validate :member_belongs_to_same_organization

  scope :latest, -> { order(created_at: :desc) }
  scope :with_status, ->(status) { status.present? ? where(status:) : all }
  scope :from_date, ->(from) { from.present? ? where("created_at >= ?", from.beginning_of_day) : all }
  scope :to_date, ->(to) { to.present? ? where("created_at <= ?", to.end_of_day) : all }

  def self.filtered(params, member:, manage_all:)
    relation = manage_all ? all : where(member:)

    relation
      .with_status(params[:status])
      .from_date(parse_date(params[:from]))
      .to_date(parse_date(params[:to]))
      .latest
  end

  def responded?
    status == "responded"
  end

  def denied?
    status == "denied"
  end

  def pending?
    status == "submitted"
  end

  private
    def member_belongs_to_same_organization
      return if member.blank? || member.organization_id == organization_id

      errors.add(:member, I18n.t("errors.messages.same_organisation"))
    end

    def self.parse_date(value)
      return if value.blank?

      Date.parse(value.to_s)
    rescue Date::Error
      nil
    end
end
