class UpdateDeliveriesController < ApplicationController
  before_action :require_communications_management!
  before_action :set_update

  def index
    @update_deliveries = @update.update_deliveries.includes(:member).latest
  end

  private
    def set_update
      @update = current_organization.updates.find(params[:update_id])
    end
end
