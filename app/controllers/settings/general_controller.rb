module Settings
  class GeneralController < BaseController
    def show
      @organization = current_organization
    end

    def update
      @organization = current_organization

      if @organization.update(organization_params)
        redirect_to settings_general_path, notice: "General settings updated."
      else
        render :show, status: :unprocessable_entity
      end
    end

    private
      def organization_params
        params.expect(
          organization: [
            :name,
            :legal_name,
            :timezone,
            :balance_date,
            :incorporated_society_number,
            :charities_registration_number,
            :primary_contact_email,
            :primary_contact_phone,
            :postal_address
          ]
        )
      end
  end
end
