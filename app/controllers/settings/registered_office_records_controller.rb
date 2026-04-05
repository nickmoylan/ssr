module Settings
  class RegisteredOfficeRecordsController < BaseController
    before_action :set_registered_office_record, only: %i[edit update]

    def create
      @registered_office_record = current_organization.registered_office_records.new(registered_office_record_params.merge(created_by: current_member))

      if @registered_office_record.save
        redirect_to settings_statutory_path, notice: "Registered office recorded."
      else
        redirect_to settings_statutory_path, alert: @registered_office_record.errors.full_messages.to_sentence
      end
    end

    def edit
    end

    def update
      if @registered_office_record.update(registered_office_record_params)
        redirect_to settings_statutory_path, notice: "Registered office record updated."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    private
      def set_registered_office_record
        @registered_office_record = current_organization.registered_office_records.find(params[:id])
      end

      def registered_office_record_params
        params.expect(registered_office_record: [ :address, :effective_on, :ended_on ])
      end
  end
end
