module Settings
  class CommunicationTemplatesController < BaseController
    before_action :require_communications_management!
    before_action :set_communication_template, only: %i[edit update]

    def new
      @communication_template = current_organization.communication_templates.new(active: true)
    end

    def create
      @communication_template = current_organization.communication_templates.new(template_params)

      if @communication_template.save
        redirect_to settings_communications_path, notice: "Template saved."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @communication_template.update(template_params)
        redirect_to settings_communications_path, notice: "Template updated."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    private
      def set_communication_template
        @communication_template = current_organization.communication_templates.find(params[:id])
      end

      def template_params
        params.expect(
          communication_template: [
            :name,
            :slug,
            :kind,
            :subject,
            :body,
            :active,
            :sort_order
          ]
        )
      end
  end
end
