class CreateDocumentSystem < ActiveRecord::Migration[8.1]
  class OrganizationRecord < ActiveRecord::Base
    self.table_name = "organizations"
  end

  class DocumentSettingRecord < ActiveRecord::Base
    self.table_name = "document_settings"
  end

  class DocumentTypeRecord < ActiveRecord::Base
    self.table_name = "document_types"
  end

  class DocumentCategoryRecord < ActiveRecord::Base
    self.table_name = "document_categories"
  end

  def up
    create_table :document_settings do |t|
      t.references :organization, null: false, foreign_key: true, index: { unique: true }
      t.string :default_visibility, null: false, default: "committee_only"
      t.timestamps
    end

    create_table :document_types do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :name, null: false
      t.string :code, null: false
      t.text :description
      t.boolean :active, null: false, default: true
      t.boolean :system_default, null: false, default: false
      t.integer :sort_order, null: false, default: 0
      t.timestamps
    end
    add_index :document_types, [ :organization_id, :code ], unique: true

    create_table :document_categories do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :name, null: false
      t.string :code, null: false
      t.text :description
      t.boolean :active, null: false, default: true
      t.integer :sort_order, null: false, default: 0
      t.timestamps
    end
    add_index :document_categories, [ :organization_id, :code ], unique: true

    create_table :documents do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :title, null: false
      t.text :description
      t.references :document_type, null: false, foreign_key: true
      t.references :document_category, null: false, foreign_key: true
      t.string :visibility, null: false
      t.references :uploaded_by, null: false, foreign_key: { to_table: :members }
      t.references :current_version, index: true
      t.text :summary
      t.jsonb :key_points_json, null: false, default: []
      t.timestamps
    end

    create_table :document_versions do |t|
      t.references :document, null: false, foreign_key: true
      t.integer :version_number, null: false
      t.references :uploaded_by, null: false, foreign_key: { to_table: :members }
      t.datetime :uploaded_at, null: false
      t.text :notes
      t.text :extracted_text
      t.string :file_format, null: false
      t.timestamps
    end
    add_index :document_versions, [ :document_id, :version_number ], unique: true

    add_foreign_key :documents, :document_versions, column: :current_version_id

    create_table :document_links do |t|
      t.references :document, null: false, foreign_key: true
      t.string :linkable_type, null: false
      t.bigint :linkable_id, null: false
      t.string :relationship_type, null: false
      t.timestamps
    end
    add_index :document_links, [ :linkable_type, :linkable_id ]
    add_index :document_links, [ :document_id, :linkable_type, :linkable_id ], unique: true, name: "index_document_links_uniqueness"

    create_table :document_conversions do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :source_document, null: false, foreign_key: { to_table: :documents }
      t.references :source_version, null: false, foreign_key: { to_table: :document_versions }
      t.string :source_format, null: false
      t.string :target_format, null: false
      t.string :status, null: false, default: "pending"
      t.references :output_document, foreign_key: { to_table: :documents }
      t.references :requested_by, null: false, foreign_key: { to_table: :members }
      t.datetime :started_at
      t.datetime :completed_at
      t.text :error_message
      t.timestamps
    end

    backfill_document_configuration
  end

  def down
    drop_table :document_conversions
    drop_table :document_links
    remove_foreign_key :documents, column: :current_version_id
    drop_table :document_versions
    drop_table :documents
    drop_table :document_categories
    drop_table :document_types
    drop_table :document_settings
  end

  private
    def backfill_document_configuration
      OrganizationRecord.find_each do |organization|
        DocumentSettingRecord.find_or_create_by!(organization_id: organization.id)

        document_types.each do |attributes|
          DocumentTypeRecord.find_or_create_by!(organization_id: organization.id, code: attributes[:code]) do |record|
            record.assign_attributes(attributes)
          end
        end

        document_categories.each do |attributes|
          DocumentCategoryRecord.find_or_create_by!(organization_id: organization.id, code: attributes[:code]) do |record|
            record.assign_attributes(attributes)
          end
        end
      end
    end

    def document_types
      [
        { name: "Constitution", code: "constitution", description: "Constitution and rules documents.", system_default: false, sort_order: 10 },
        { name: "Policy", code: "policy", description: "Policies and internal standards.", system_default: false, sort_order: 20 },
        { name: "AGM Minutes", code: "agm_minutes", description: "Annual general meeting minutes.", system_default: false, sort_order: 30 },
        { name: "Committee Minutes", code: "committee_minutes", description: "Routine committee minutes.", system_default: false, sort_order: 40 },
        { name: "Financial Report", code: "financial_report", description: "Financial statements and reporting packs.", system_default: false, sort_order: 50 },
        { name: "Correspondence", code: "correspondence", description: "Letters and formal correspondence.", system_default: false, sort_order: 60 },
        { name: "General", code: "general", description: "General shared organisation documents.", system_default: true, sort_order: 70 }
      ]
    end

    def document_categories
      [
        { name: "Governance", code: "governance", description: "Meetings, decisions, and officer records.", sort_order: 10 },
        { name: "Compliance", code: "compliance", description: "Constitution, policies, and compliance evidence.", sort_order: 20 },
        { name: "Operations", code: "operations", description: "Event briefs, rosters, and running-day records.", sort_order: 30 },
        { name: "Communications", code: "communications", description: "Member notices and outward communications.", sort_order: 40 },
        { name: "People", code: "people", description: "Member-related records and internal forms.", sort_order: 50 },
        { name: "Finance", code: "finance", description: "Reports and finance coordination records.", sort_order: 60 },
        { name: "General", code: "general", description: "Everything else that still belongs in the central record.", sort_order: 70 }
      ]
    end
end
