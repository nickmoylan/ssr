class InformationRequestsController < ApplicationController
  before_action :set_information_request, only: %i[show edit update]

  def index
    @information_requests = InformationRequest.filtered(
      params,
      member: current_member,
      manage_all: current_member.can_manage_governance?
    ).where(organization: current_organization).includes(:member)
  end

  def show
  end

  def new
    @information_request = current_organization.information_requests.new(member: current_member)
  end

  def create
    @information_request = current_organization.information_requests.new(information_request_params.merge(member: current_member))

    if @information_request.save
      redirect_to @information_request, notice: "Information request submitted."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    require_governance_management!
  end

  def update
    require_governance_management!

    if @information_request.update(response_params.merge(responded_at: responded_at_for(response_params[:status])))
      redirect_to @information_request, notice: "Information request updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private
    def set_information_request
      @information_request = if current_member.can_manage_governance?
        current_organization.information_requests.includes(:member).find(params[:id])
      else
        current_organization.information_requests.includes(:member).find_by!(id: params[:id], member: current_member)
      end
    end

    def information_request_params
      params.expect(information_request: [ :request_text ])
    end

    def response_params
      params.expect(information_request: [ :status, :response ])
    end

    def responded_at_for(status)
      status.in?(%w[responded denied]) ? Time.current : nil
    end
end
