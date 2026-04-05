class InterestRegisterEntriesController < ApplicationController
  before_action :require_governance_management!
  before_action :set_interest_disclosure
  before_action :set_interest_register_entry, only: :update

  def create
    @interest_register_entry = @interest_disclosure.interest_register_entries.new(interest_register_entry_params.merge(organization: current_organization))

    if @interest_register_entry.save
      redirect_to @interest_disclosure, notice: "Register entry added."
    else
      redirect_to @interest_disclosure, alert: @interest_register_entry.errors.full_messages.to_sentence
    end
  end

  def update
    if @interest_register_entry.update(interest_register_entry_params)
      redirect_to @interest_disclosure, notice: "Register entry updated."
    else
      redirect_to @interest_disclosure, alert: @interest_register_entry.errors.full_messages.to_sentence
    end
  end

  private
    def set_interest_disclosure
      @interest_disclosure = current_organization.interest_disclosures.find(params[:interest_disclosure_id])
    end

    def set_interest_register_entry
      @interest_register_entry = @interest_disclosure.interest_register_entries.find(params[:id])
    end

    def interest_register_entry_params
      permitted = params.expect(interest_register_entry: [ :related_reference, :related_type, :related_id, :action_taken, :recusal_required, :recusal_recorded ])
      related_type, related_id = permitted.delete(:related_reference).to_s.split(":", 2)
      permitted[:related_type] = related_type if permitted[:related_type].blank? && related_type.present?
      permitted[:related_id] = related_id if permitted[:related_id].blank? && related_id.present?
      permitted
    end
end
