module Settings
  class CommunicationsController < BaseController
    before_action :require_communications_management!

    def show
      @communication_setting = settings_record(:communication_setting)
      @communication_templates = current_organization.communication_templates.ordered
    end

    def update
      @communication_setting = settings_record(:communication_setting)
      @communication_templates = current_organization.communication_templates.ordered

      if @communication_setting.update(communication_setting_params)
        redirect_to settings_communications_path, notice: "Communication settings updated."
      else
        render :show, status: :unprocessable_entity
      end
    end

    private
      def communication_setting_params
        params.expect(
          communication_setting: [
            :default_sender_name,
            :default_sender_email,
            :default_reply_to_email,
            :update_warning_threshold_days
          ]
        )
      end
  end
end
