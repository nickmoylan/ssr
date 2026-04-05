module Settings
  class AiController < BaseController
    def show
      @ai_setting = settings_record(:ai_setting)
      @recent_ai_runs = current_organization.ai_runs.latest.limit(5)
    end

    def update
      @ai_setting = settings_record(:ai_setting)

      @ai_setting.assign_attributes(ai_setting_params.except(:provider_api_key, :clear_provider_api_key))
      @ai_setting.provider_api_key = ai_setting_params[:provider_api_key] if ai_setting_params[:provider_api_key].present?
      @ai_setting.clear_provider_api_key = ai_setting_params[:clear_provider_api_key]

      if @ai_setting.save
        redirect_to settings_ai_path, notice: "AI settings updated."
      else
        @recent_ai_runs = current_organization.ai_runs.latest.limit(5)
        render :show, status: :unprocessable_entity
      end
    end

    private
      def ai_setting_params
        params.expect(
          ai_setting: [
            :enabled,
            :drafting_enabled,
            :summaries_enabled,
            :analysis_enabled,
            :provider_name,
            :provider_model,
            :provider_api_key,
            :clear_provider_api_key
          ]
        )
      end
  end
end
