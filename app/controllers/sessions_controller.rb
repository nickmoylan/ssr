class SessionsController < ApplicationController
  skip_before_action :require_authentication, only: %i[new create]

  def new
    redirect_to dashboard_path if current_member
  end

  def create
    @member = Member.find_by(email: params[:email].to_s.downcase.strip)

    if @member&.active? && @member.authenticate(params[:password])
      session[:member_id] = @member.id
      redirect_to dashboard_path, notice: "Welcome back, #{@member.first_name}."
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
