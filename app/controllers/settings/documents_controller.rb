module Settings
  class DocumentsController < BaseController
    def show
      load_state
    end

    def update
      @document_setting = settings_record(:document_setting)

      if @document_setting.update(document_setting_params)
        redirect_to settings_documents_path, notice: "Document defaults updated."
      else
        load_state
        render :show, status: :unprocessable_entity
      end
    end

    private
      def load_state
        @document_setting = settings_record(:document_setting)
        @document_types = current_organization.document_types.ordered
        @document_categories = current_organization.document_categories.ordered
        @document_type ||= current_organization.document_types.new(active: true)
        @document_category ||= current_organization.document_categories.new(active: true)
      end

      def document_setting_params
        params.expect(document_setting: [ :default_visibility ])
      end
  end
end
