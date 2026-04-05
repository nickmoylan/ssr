module Settings
  class DocumentCategoriesController < BaseController
    before_action :set_document_category, only: %i[edit update]

    def index
      redirect_to settings_documents_path
    end

    def create
      @document_category = current_organization.document_categories.new(document_category_params)

      if @document_category.save
        redirect_to settings_documents_path, notice: "Document category saved."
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
      if @document_category.update(document_category_params)
        redirect_to settings_documents_path, notice: "Document category updated."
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

      def set_document_category
        @document_category = current_organization.document_categories.find(params[:id])
      end

      def document_category_params
        params.expect(document_category: [ :name, :code, :description, :active, :sort_order ])
      end
  end
end
