class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  before_action :resume_session
  before_action :require_authentication

  helper_method :current_member, :current_organization, :email_delivery_configured?, :settings_resolver, :recent_notifications, :unread_notifications_count

  private
    def current_member
      Current.member
    end

    def current_organization
      Current.organization
    end

    def resume_session
      return unless session[:member_id]

      member = Member.includes(
        :organization,
        :memberships,
        :role_assignments,
        :officer_appointments
      ).find_by(id: session[:member_id])

      Current.member = member if member&.active?
      Current.organization = Current.member&.organization || Organization.first
    end

    def require_authentication
      return if current_member.present?

      reset_session if session[:member_id]
      redirect_to new_session_path, alert: "Sign in to continue."
    end

    def require_people_management!
      return if current_member&.can_manage_members?

      redirect_back fallback_location: dashboard_path, alert: "You do not have permission for that."
    end

    def require_governance_management!
      return if current_member&.can_manage_governance?

      redirect_back fallback_location: dashboard_path, alert: "You do not have permission for that."
    end

    def require_communications_management!
      return if current_member&.can_manage_communications?

      redirect_back fallback_location: dashboard_path, alert: "You do not have permission for that."
    end

    def require_roster_management!
      return if current_member&.can_manage_roster?

      redirect_back fallback_location: dashboard_path, alert: "You do not have permission for that."
    end

    def email_delivery_configured?
      settings_resolver&.email_ready? == true
    end

    def settings_resolver
      @settings_resolver ||= current_organization&.settings_resolver
    end

    def recent_notifications
      return Notification.none if current_member.blank?

      current_member.notifications.latest.limit(5)
    end

    def unread_notifications_count
      return 0 if current_member.blank?

      current_member.notifications.unread.count
    end
end
