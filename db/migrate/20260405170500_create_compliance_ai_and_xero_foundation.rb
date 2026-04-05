class CreateComplianceAiAndXeroFoundation < ActiveRecord::Migration[8.1]
  def change
    create_table :compliance_frameworks do |t|
      t.string :slug, null: false
      t.string :name, null: false
      t.string :version, null: false
      t.string :jurisdiction, null: false
      t.boolean :active, null: false, default: true
      t.timestamps

      t.index :slug, unique: true
    end

    create_table :compliance_requirements do |t|
      t.references :framework, null: false, foreign_key: { to_table: :compliance_frameworks }
      t.string :code, null: false
      t.string :title, null: false
      t.text :description, null: false
      t.string :category, null: false
      t.string :severity, null: false
      t.string :evidence_type, null: false
      t.string :rule_key
      t.jsonb :metadata_json, null: false, default: {}
      t.boolean :active, null: false, default: true
      t.integer :sort_order, null: false, default: 0
      t.timestamps

      t.index [ :framework_id, :code ], unique: true
    end

    create_table :constitution_documents do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :version_label, null: false
      t.date :effective_on, null: false
      t.string :extraction_status, null: false, default: "pending"
      t.datetime :extracted_at
      t.text :extraction_error_message
      t.timestamps
    end

    create_table :constitution_clauses do |t|
      t.references :constitution_document, null: false, foreign_key: true
      t.string :clause_number, null: false
      t.string :heading
      t.text :body, null: false
      t.integer :page_number
      t.integer :position, null: false, default: 0
      t.timestamps

      t.index [ :constitution_document_id, :clause_number ], name: "index_constitution_clauses_on_document_and_number", unique: true
    end

    create_table :clause_mappings do |t|
      t.references :constitution_clause, null: false, foreign_key: true
      t.references :compliance_requirement, null: false, foreign_key: true
      t.string :status, null: false
      t.text :rationale
      t.boolean :ai_generated, null: false, default: false
      t.references :reviewed_by, foreign_key: { to_table: :members }
      t.datetime :reviewed_at
      t.timestamps

      t.index [ :constitution_clause_id, :compliance_requirement_id ], name: "index_clause_mappings_uniqueness", unique: true
    end

    create_table :compliance_findings do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :compliance_requirement, null: false, foreign_key: true
      t.references :constitution_clause, foreign_key: true
      t.string :status, null: false
      t.text :summary, null: false
      t.text :evidence
      t.text :recommendation
      t.string :source_type
      t.bigint :source_id
      t.datetime :reviewed_at
      t.timestamps

      t.index [ :organization_id, :compliance_requirement_id ], name: "index_compliance_findings_uniqueness", unique: true
      t.index [ :source_type, :source_id ]
    end

    create_table :compliance_actions do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :compliance_finding, null: false, foreign_key: true
      t.references :action_item, null: false, foreign_key: true
      t.timestamps

      t.index [ :compliance_finding_id, :action_item_id ], unique: true
    end

    create_table :ai_runs do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: { to_table: :members }
      t.string :assistant_name, null: false
      t.string :context_type, null: false
      t.bigint :context_id, null: false
      t.jsonb :input_payload, null: false, default: {}
      t.jsonb :output_payload, null: false, default: {}
      t.boolean :accepted, null: false, default: false
      t.boolean :edited, null: false, default: false
      t.datetime :accepted_at
      t.timestamps

      t.index [ :context_type, :context_id ]
      t.index [ :organization_id, :assistant_name ]
    end

    create_table :xero_connections do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :tenant_id, null: false
      t.string :tenant_name
      t.string :scopes, array: true, null: false, default: []
      t.text :token_payload_ciphertext
      t.datetime :token_expires_at
      t.datetime :connected_at, null: false
      t.datetime :disconnected_at
      t.datetime :webhook_verified_at
      t.timestamps

      t.index [ :organization_id, :tenant_id ], unique: true
    end

    create_table :finance_snapshots do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :snapshot_type, null: false
      t.date :as_of_date, null: false
      t.jsonb :payload_json, null: false, default: {}
      t.datetime :fetched_at, null: false
      t.timestamps

      t.index [ :organization_id, :snapshot_type, :as_of_date ], name: "index_finance_snapshots_uniqueness", unique: true
    end

    create_table :finance_references do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :reference_type, null: false
      t.string :external_id, null: false
      t.string :label, null: false
      t.string :url
      t.jsonb :payload_json, null: false, default: {}
      t.timestamps

      t.index [ :organization_id, :reference_type, :external_id ], name: "index_finance_references_uniqueness", unique: true
    end
  end
end
