class InterestDisclosuresController < ApplicationController
  before_action :require_governance_management!
  before_action :set_interest_disclosure, only: %i[show edit update]

  def index
    @interest_disclosures = current_organization.interest_disclosures.includes(:member, :interest_register_entries).with_status(params[:status]).searching(params[:query]).latest
  end

  def show
    @interest_register_entry = @interest_disclosure.interest_register_entries.new(organization: current_organization)
  end

  def new
    @interest_disclosure = current_organization.interest_disclosures.new(member: current_member, disclosed_on: Date.current)
  end

  def create
    @interest_disclosure = current_organization.interest_disclosures.new(interest_disclosure_params)

    InterestDisclosure.transaction do
      @interest_disclosure.save!
      create_initial_register_entry!
    end

    redirect_to @interest_disclosure, notice: "Interest disclosure recorded."
  rescue ActiveRecord::RecordInvalid => error
    merge_nested_errors_into_disclosure(error.record)
    render :new, status: :unprocessable_entity
  rescue ActiveRecord::RecordNotFound
    @interest_disclosure.errors.add(:base, "The related matter could not be found.")
    render :new, status: :unprocessable_entity
  end

  def edit
  end

  def update
    if @interest_disclosure.update(interest_disclosure_params)
      redirect_to @interest_disclosure, notice: "Interest disclosure updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private
    def set_interest_disclosure
      @interest_disclosure = current_organization.interest_disclosures.find(params[:id])
    end

    def interest_disclosure_params
      params.expect(interest_disclosure: [ :member_id, :title, :description, :interest_type, :disclosed_on, :active, :notes ])
    end

    def create_initial_register_entry!
      related_type = params.dig(:interest_disclosure, :related_type)
      related_id = params.dig(:interest_disclosure, :related_id)
      action_taken = params.dig(:interest_disclosure, :action_taken)

      return if related_type.blank? && action_taken.blank?

      @interest_disclosure.interest_register_entries.create!(
        organization: current_organization,
        related: related_record(related_type, related_id),
        action_taken: action_taken.presence || "Disclosure recorded",
        recusal_required: ActiveModel::Type::Boolean.new.cast(params.dig(:interest_disclosure, :recusal_required)),
        recusal_recorded: ActiveModel::Type::Boolean.new.cast(params.dig(:interest_disclosure, :recusal_recorded))
      )
    end

    def related_record(related_type, related_id)
      return if related_type.blank? || related_id.blank?

      case related_type
      when "Meeting"
        current_organization.meetings.find(related_id)
      when "Decision"
        current_organization.decisions.find(related_id)
      when "ActionItem"
        current_organization.action_items.find(related_id)
      end
    end

    def merge_nested_errors_into_disclosure(record)
      return if record.equal?(@interest_disclosure)

      record.errors.full_messages.each do |message|
        @interest_disclosure.errors.add(:base, message)
      end
    end
end
