class BackfillAnnualReportDocumentType < ActiveRecord::Migration[8.1]
  def up
    Organization.find_each do |organization|
      DocumentType.ensure_defaults_for!(organization)
    end
  end

  def down
    DocumentType.where(code: "annual_report").find_each do |document_type|
      next if document_type.documents.exists?

      document_type.destroy!
    end
  end
end
