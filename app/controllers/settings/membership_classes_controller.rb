module Settings
  class MembershipClassesController < BaseController
    before_action :set_membership_class, only: %i[edit update]

    def index
      @membership_classes = current_organization.membership_classes.ordered
      @membership_class = current_organization.membership_classes.new(active: true)
    end

    def create
      @membership_class = current_organization.membership_classes.new(membership_class_params)

      if @membership_class.save
        redirect_to settings_membership_classes_path, notice: "Membership class saved."
      else
        @membership_classes = current_organization.membership_classes.ordered
        render :index, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @membership_class.update(membership_class_params)
        redirect_to settings_membership_classes_path, notice: "Membership class updated."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    private
      def set_membership_class
        @membership_class = current_organization.membership_classes.find(params[:id])
      end

      def membership_class_params
        params.expect(
          membership_class: [
            :name,
            :code,
            :description,
            :voting_rights,
            :eligible_for_office,
            :receives_publications,
            :active,
            :system_default,
            :sort_order
          ]
        )
      end
  end
end
