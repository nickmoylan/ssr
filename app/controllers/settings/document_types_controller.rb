module Settings
  class DocumentTypesController < BaseController
    before_action :set_document_type, only: %i[edit update]

    def index
      redirect_to settings_documents_path
    end

    def create
      @document_type = current_organization.document_types.new(document_type_params)

      if @document_type.save
        redirect_to settings_documents_path, notice: "Document type saved."
      else
        load_state
        render "settings/documents/show", status: :unprocessable_entity
      end
    end

    def edit
      @document_types = current_organization.document_types.ordered
      @document_categories = current_organization.document_categories.ordered
    end

    def update
      if @document_type.update(document_type_params)
        redirect_to settings_documents_path, notice: "Document type updated."
      else
        @document_types = current_organization.document_types.ordered
        @document_categories = current_organization.document_categories.ordered
        render :edit, status: :unprocessable_entity
      end
    end

    private
      def load_state
        @document_types = current_organization.document_types.ordered
        @document_categories = current_organization.document_categories.ordered
        @document_type ||= current_organization.document_types.new(active: true)
        @document_category ||= current_organization.document_categories.new(active: true)
        @document_setting = settings_record(:document_setting)
      end

      def set_document_type
        @document_type = current_organization.document_types.find(params[:id])
      end

      def document_type_params
        params.expect(document_type: [ :name, :code, :description, :active, :system_default, :sort_order ])
      end
  end
end
