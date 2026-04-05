module Settings
  class SystemErrorsController < BaseController
    before_action :set_system_error, only: %i[show update]

    def index
      @system_errors = filtered_system_errors.limit(100)
      @module_names = scoped_system_errors.distinct.order(:module_name).pluck(:module_name)
    end

    def show
    end

    def update
      if @system_error.update(params.expect(system_error: [ :status ]))
        redirect_to settings_system_error_path(@system_error), notice: "Error status updated."
      else
        render :show, status: :unprocessable_entity
      end
    end

    private
      def set_system_error
        @system_error = scoped_system_errors.find(params[:id])
      end

      def filtered_system_errors
        scoped_system_errors
          .latest
          .with_status(params[:status])
          .with_severity(params[:severity])
          .with_module_name(params[:module_name])
          .searching(params[:query])
          .from_date(params[:from])
          .to_date(params[:to])
          .for_organization(params[:organization_id])
      end

      def scoped_system_errors
        SystemError.where(organization_id: current_organization.id).or(SystemError.where(organization_id: nil))
      end
  end
end
