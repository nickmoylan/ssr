module Settings
  class GroupsController < BaseController
    before_action :set_group, only: %i[edit update]

    def index
      @groups = current_organization.groups.ordered
      @group = current_organization.groups.new(active: true)
    end

    def create
      @group = current_organization.groups.new(group_params)

      if @group.save
        redirect_to settings_groups_path, notice: "Group saved."
      else
        @groups = current_organization.groups.ordered
        render :index, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @group.update(group_params)
        redirect_to settings_groups_path, notice: "Group updated."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    private
      def set_group
        @group = current_organization.groups.find(params[:id])
      end

      def group_params
        params.expect(group: [ :name, :code, :kind, :description, :active, :subcommittee, :sort_order ])
      end
  end
end
