module Settings
  class IntegrationsController < BaseController
    def show
      @integration_setting = settings_record(:integration_setting)
      load_provider_statuses
      load_foundation_state
    end

    def update
      @integration_setting = settings_record(:integration_setting)

      if @integration_setting.update(
        params.expect(
          integration_setting: [
            :xero_notes,
            :zoom_notes,
            :teams_notes,
            :default_meeting_provider,
            :zoom_launch_enabled,
            :teams_launch_enabled
          ]
        )
      )
        redirect_to settings_integrations_path, notice: "Integration settings updated."
      else
        load_provider_statuses
        load_foundation_state
        render :show, status: :unprocessable_entity
      end
    end

    private
      def load_provider_statuses
        @xero_status = settings_resolver.provider_status("xero")
        @zoom_status = settings_resolver.provider_status("zoom")
        @teams_status = settings_resolver.provider_status("teams")
      end

      def load_foundation_state
        @xero_configuration = Xero::Configuration.new
        @xero_connection = current_organization.xero_connections.active.latest.first
        @latest_finance_snapshot = current_organization.finance_snapshots.latest.first
        @finance_reference_count = current_organization.finance_references.count
      end
  end
end
