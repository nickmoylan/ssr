class DocumentVersionsController < ApplicationController
  before_action :require_document_management!
  before_action :set_document

  def create
    @document.add_version!(
      file: version_params[:file],
      uploaded_by: current_member,
      notes: version_params[:notes]
    )

    redirect_to @document, notice: "New document version uploaded."
  rescue ActiveRecord::RecordInvalid => error
    redirect_to @document, alert: error.record.errors.full_messages.to_sentence
  end

  private
    def set_document
      @document = current_organization.documents.find(params[:document_id])
    end

    def version_params
      params.expect(document_version: [ :file, :notes ])
    end
end
