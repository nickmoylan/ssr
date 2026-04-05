class DisputePartiesController < ApplicationController
  before_action :require_governance_management!
  before_action :set_dispute
  before_action :set_dispute_party, only: :update

  def create
    @dispute_party = @dispute.dispute_parties.new(dispute_party_params)

    if @dispute_party.save
      redirect_to @dispute, notice: "Dispute party recorded."
    else
      redirect_to @dispute, alert: @dispute_party.errors.full_messages.to_sentence
    end
  end

  def update
    if @dispute_party.update(dispute_party_params)
      redirect_to @dispute, notice: "Dispute party updated."
    else
      redirect_to @dispute, alert: @dispute_party.errors.full_messages.to_sentence
    end
  end

  private
    def set_dispute
      @dispute = current_organization.disputes.find(params[:dispute_id])
    end

    def set_dispute_party
      @dispute_party = @dispute.dispute_parties.find(params[:id])
    end

    def dispute_party_params
      permitted = params.expect(dispute_party: [ :role_in_dispute, :party_type, :party_id, :full_name, :email, :notified_at, :responded_at ])
      return permitted unless permitted[:party_type] == "Member"

      permitted[:party_id] = nil if permitted[:party_id].blank?
      permitted
    end
end
