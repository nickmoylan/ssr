class OrganizationMembershipsController < ApplicationController
  def switch
    membership = current_user.active_memberships.find(params[:id])
    session[:organization_membership_id] = membership.id
    destination = post_authentication_destination_for(membership)
    redirect_to destination.fetch(:path),
      notice: "Switched to #{membership.organization.name}.",
      alert: destination[:alert]
  end
end
