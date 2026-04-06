class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  before_action :resume_session
  before_action :require_authentication

  helper_method :current_user, :current_membership, :current_member, :current_organization, :email_delivery_configured?, :settings_resolver, :recent_notifications, :unread_notifications_count, :can_manage_people?, :can_manage_governance?, :can_manage_communications?, :can_manage_roster?, :can_manage_documents?, :can_view_settings?, :can_view_compliance?, :can_create_member?, :can_create_meeting?, :can_create_decision?, :can_create_action_item?, :can_manage_action_item?, :can_respond_to_decision_approval?, :can_use_ai_assistant?

  private
    def current_user
      Current.user
    end

    def current_membership
      Current.organization_membership
    end

    def current_member
      Current.member
    end

    def current_organization
      Current.organization
    end

    def resume_session
      return unless session[:user_id]

      user = User.active.includes(organization_memberships: [ :organization, :member ]).find_by(id: session[:user_id])
      membership = selected_membership_for(user)

      Current.user = user
      Current.organization_membership = membership
      Current.organization = membership&.organization
      Current.member = membership&.member
    end

    def require_authentication
      return if current_user.present? && current_membership.present? && current_member.present?

      reset_session if session[:user_id]
      redirect_to new_session_path, alert: "Sign in to continue."
    end

    def require_people_management!
      return if can_manage_people?

      redirect_back fallback_location: dashboard_path, alert: "You do not have permission for that."
    end

    def require_governance_management!
      return if can_manage_governance?

      redirect_back fallback_location: dashboard_path, alert: "You do not have permission for that."
    end

    def require_communications_management!
      return if can_manage_communications?

      redirect_back fallback_location: dashboard_path, alert: "You do not have permission for that."
    end

    def require_roster_management!
      return if can_manage_roster?

      redirect_back fallback_location: dashboard_path, alert: "You do not have permission for that."
    end

    def require_document_management!
      return if can_manage_documents?

      redirect_back fallback_location: dashboard_path, alert: "You do not have permission for that."
    end

    def require_settings_management!
      return if current_membership&.can_manage_settings?

      redirect_back fallback_location: dashboard_path, alert: "You do not have permission for that."
    end

    def email_delivery_configured?
      settings_resolver&.email_ready? == true
    end

    def settings_resolver
      @settings_resolver ||= current_organization&.settings_resolver
    end

    def can_manage_people?
      current_membership&.can_manage_settings? || current_member&.can_manage_members?
    end

    def can_manage_governance?
      current_membership&.can_manage_governance? || current_member&.can_manage_governance?
    end

    def can_manage_communications?
      current_membership&.can_manage_communications? || current_member&.can_manage_communications?
    end

    def can_manage_roster?
      current_membership&.can_manage_roster? || current_member&.can_manage_roster?
    end

    def can_manage_documents?
      current_membership&.can_manage_documents? || current_member&.can_manage_documents?
    end

    def can_view_settings?
      current_membership&.can_manage_settings?
    end

    def can_view_compliance?
      can_manage_governance?
    end

    def can_create_member?
      can_manage_people?
    end

    def can_create_meeting?
      can_manage_governance?
    end

    def can_create_decision?
      can_manage_governance?
    end

    def can_create_action_item?
      can_manage_governance?
    end

    def can_manage_action_item?(action_item)
      can_manage_governance? || action_item.owner == current_member
    end

    def can_respond_to_decision_approval?(approval)
      can_manage_governance? || approval.approver == current_member
    end

    def can_use_ai_assistant?(assistant_name)
      case assistant_name
      when "decision_extractor", "action_extractor", "constitution_mapper", "compliance_analyzer", "governance_gap_analyzer", "meeting_reconstructor"
        can_manage_governance?
      when "update_writer"
        can_manage_communications?
      when "document_summarizer"
        can_manage_documents?
      else
        false
      end
    end

    def recent_notifications
      return Notification.none if current_member.blank?

      current_member.notifications.latest.limit(5)
    end

    def unread_notifications_count
      return 0 if current_member.blank?

      current_member.notifications.unread.count
    end

    def selected_membership_for(user)
      return if user.blank?

      memberships = user.active_memberships
      return if memberships.empty?

      membership = memberships.find { |record| record.id == session[:organization_membership_id] }
      membership ||= memberships.first
      session[:organization_membership_id] = membership.id
      membership
    end

    def post_authentication_destination_for(membership)
      return { path: new_registration_path } if membership.blank?

      if membership.organization.active_governance_rule_set.blank?
        if membership.can_manage_settings?
          { path: onboarding_path }
        else
          {
            path: dashboard_path,
            alert: "This workspace is still being set up. Ask an organization admin to finish onboarding."
          }
        end
      else
        { path: dashboard_path }
      end
    end
end
