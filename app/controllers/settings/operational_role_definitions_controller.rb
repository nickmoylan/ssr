module Settings
  class OperationalRoleDefinitionsController < BaseController
    before_action :require_roster_management!
    before_action :set_operational_role_definition, only: :update

    def index
      @operational_role_definitions = current_organization.operational_role_definitions.ordered
      @operational_role_definition = current_organization.operational_role_definitions.new(active: true)
    end

    def create
      if params[:restore_defaults].present?
        OperationalRoleDefinition.ensure_defaults_for!(current_organization)
        redirect_to settings_operational_role_definitions_path, notice: "Default roster roles restored."
        return
      end

      @operational_role_definition = current_organization.operational_role_definitions.new(operational_role_definition_params)

      if @operational_role_definition.save
        redirect_to settings_operational_role_definitions_path, notice: "Roster role saved."
      else
        @operational_role_definitions = current_organization.operational_role_definitions.ordered
        render :index, status: :unprocessable_entity
      end
    end

    def edit
      @operational_role_definition = current_organization.operational_role_definitions.find(params[:id])
    end

    def update
      if @operational_role_definition.update(operational_role_definition_params)
        redirect_to settings_operational_role_definitions_path, notice: "Roster role updated."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    private
      def set_operational_role_definition
        @operational_role_definition = current_organization.operational_role_definitions.find(params[:id])
      end

      def operational_role_definition_params
        params.expect(
          operational_role_definition: [
            :name,
            :code,
            :description,
            :active,
            :sort_order
          ]
        )
      end
  end
end
