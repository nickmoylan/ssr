module Settings
  class XeroConnectionController < BaseController
    prepend_before_action :resume_xero_oauth_membership!, only: :callback

    def connect
      configuration = Xero::Configuration.new
      return redirect_to settings_integrations_path, alert: "Xero client credentials are not fully configured." unless configuration.ready?

      state = SecureRandom.hex(24)
      session[:xero_oauth_state] = {
        "state" => state,
        "organization_id" => current_organization.id,
        "organization_membership_id" => current_membership.id
      }
      redirect_to Xero::Client.new(state:).authorization_url, allow_other_host: true
    rescue StandardError => error
      SystemError.capture!(
        error:,
        module_name: "xero.connection",
        severity: "error",
        organization: current_organization
      )
      redirect_to settings_integrations_path, alert: "Xero could not start the connection flow."
    end

    def callback
      oauth_state = session.delete(:xero_oauth_state)
      expected_state = oauth_state&.fetch("state", nil)
      return redirect_to settings_integrations_path, alert: "Xero authorisation could not be verified." if expected_state.blank? || params[:state] != expected_state

      client = Xero::Client.new(state: params[:state])
      token_set = client.token_set_from_callback(params.to_unsafe_h)
      tenant = client.latest_tenant(token_set:)
      return redirect_to settings_integrations_path, alert: "Xero did not return a tenant connection." if tenant.blank? || tenant["tenant_id"].blank?

      connection = current_organization.xero_connections.find_or_initialize_by(tenant_id: tenant["tenant_id"])
      connection.connected_at ||= Time.current
      connection.connect!(token_set:, tenant_name: tenant["tenant_name"], connected_at: Time.current)

      redirect_to settings_integrations_path, notice: "Xero connected."
    rescue StandardError => error
      SystemError.capture!(
        error:,
        module_name: "xero.connection",
        severity: "error",
        organization: current_organization
      )
      redirect_to settings_integrations_path, alert: "Xero could not finish the connection flow."
    end

    def destroy
      connection = current_organization.xero_connections.active.latest.first
      return redirect_to settings_integrations_path, alert: "No active Xero connection was found." unless connection

      Xero::Client.new.revoke(token_set: connection.token_set) if connection.usable_token_set?
      connection.disconnect!
      redirect_to settings_integrations_path, notice: "Xero disconnected."
    rescue StandardError => error
      SystemError.capture!(
        error:,
        module_name: "xero.connection",
        severity: "error",
        organization: current_organization
      )
      redirect_to settings_integrations_path, alert: "Xero could not be disconnected cleanly."
    end

    private
      def resume_xero_oauth_membership!
        oauth_state = session[:xero_oauth_state]
        return if oauth_state.blank?
        user = User.active.includes(organization_memberships: [ :organization, :member ]).find_by(id: session[:user_id])
        return if user.blank?

        target_membership = user.active_memberships.find_by(
          id: oauth_state["organization_membership_id"],
          organization_id: oauth_state["organization_id"]
        )
        return if target_membership.blank?
        return if current_membership == target_membership

        Current.user = user
        session[:organization_membership_id] = target_membership.id
        Current.organization_membership = target_membership
        Current.organization = target_membership.organization
        Current.member = target_membership.member
      end
  end
end
