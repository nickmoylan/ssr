module Settings
  class BrandingController < BaseController
    def show
      @branding_setting = settings_record(:branding_setting)
    end

    def update
      @branding_setting = settings_record(:branding_setting)

      if @branding_setting.update(branding_setting_params)
        redirect_to settings_branding_path, notice: "Branding settings updated."
      else
        render :show, status: :unprocessable_entity
      end
    end

    private
      def branding_setting_params
        params.expect(branding_setting: [ :display_label, :short_label, :publication_label ])
      end
  end
end
