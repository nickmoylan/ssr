class SessionsController < ApplicationController
  skip_before_action :require_authentication, only: %i[new create]

  def new
    redirect_to dashboard_path if current_user
  end

  def create
    @user = User.find_by(email: params[:email].to_s.downcase.strip)
    membership = @user&.active_memberships&.first

    if @user&.active? && @user.authenticate(params[:password]) && membership.present?
      session[:user_id] = @user.id
      session[:organization_membership_id] = membership.id
      destination = post_authentication_destination_for(membership)
      redirect_to destination.fetch(:path), notice: "Welcome back, #{@user.name.split.first}.", alert: destination[:alert]
    else
      flash.now[:alert] = "That email and password combination did not match."
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    reset_session
    redirect_to new_session_path, notice: "You have been signed out."
  end
end
