class AddSettingsAndSystemSetup < ActiveRecord::Migration[8.1]
  class OrganizationRecord < ActiveRecord::Base
    self.table_name = "organizations"
  end

  class MembershipClassRecord < ActiveRecord::Base
    self.table_name = "membership_classes"
  end

  class RoleDefinitionRecord < ActiveRecord::Base
    self.table_name = "role_definitions"
  end

  class GroupRecord < ActiveRecord::Base
    self.table_name = "groups"
  end

  class CommunicationTemplateRecord < ActiveRecord::Base
    self.table_name = "communication_templates"
  end

  class CommunicationSettingRecord < ActiveRecord::Base
    self.table_name = "communication_settings"
  end

  class EmailSettingRecord < ActiveRecord::Base
    self.table_name = "email_settings"
  end

  class BrandingSettingRecord < ActiveRecord::Base
    self.table_name = "branding_settings"
  end

  class IntegrationSettingRecord < ActiveRecord::Base
    self.table_name = "integration_settings"
  end

  class AiSettingRecord < ActiveRecord::Base
    self.table_name = "ai_settings"
  end

  class ComplianceSettingRecord < ActiveRecord::Base
    self.table_name = "compliance_settings"
  end

  def up
    change_table :organizations, bulk: true do |t|
      t.date :balance_date
      t.string :incorporated_society_number
      t.string :charities_registration_number
      t.string :primary_contact_email
      t.string :primary_contact_phone
      t.text :postal_address
    end

    rename_column :membership_classes, :position, :sort_order
    change_column_default :membership_classes, :sort_order, 0
    add_column :membership_classes, :code, :string
    add_column :membership_classes, :voting_rights, :boolean, default: false, null: false
    add_column :membership_classes, :eligible_for_office, :boolean, default: false, null: false
    add_column :membership_classes, :receives_publications, :boolean, default: true, null: false
    add_column :membership_classes, :system_default, :boolean, default: false, null: false

    rename_column :role_definitions, :position, :sort_order
    rename_column :role_definitions, :officer, :officer_role
    change_column_default :role_definitions, :sort_order, 0
    change_column_null :role_definitions, :canonical_kind, true
    add_column :role_definitions, :code, :string
    add_column :role_definitions, :description, :text
    add_column :role_definitions, :elected, :boolean, default: false, null: false
    add_column :role_definitions, :appointable, :boolean, default: true, null: false

    add_column :groups, :code, :string
    add_column :groups, :kind, :string, default: "working_group", null: false
    add_column :groups, :sort_order, :integer, default: 0, null: false

    add_column :communication_templates, :kind, :string
    add_column :communication_templates, :active, :boolean, default: true, null: false
    add_column :communication_templates, :sort_order, :integer, default: 0, null: false

    create_table :communication_settings do |t|
      t.references :organization, null: false, foreign_key: true, index: { unique: true }
      t.string :default_sender_name
      t.string :default_sender_email
      t.string :default_reply_to_email
      t.integer :update_warning_threshold_days, null: false, default: 30
      t.timestamps
    end

    create_table :email_settings do |t|
      t.references :organization, null: false, foreign_key: true, index: { unique: true }
      t.string :last_test_recipient_email
      t.string :last_test_status, null: false, default: "never_run"
      t.text :last_test_message
      t.datetime :last_test_requested_at
      t.datetime :last_test_completed_at
      t.timestamps
    end

    create_table :branding_settings do |t|
      t.references :organization, null: false, foreign_key: true, index: { unique: true }
      t.string :display_label
      t.string :short_label
      t.string :publication_label, null: false, default: "Member update"
      t.timestamps
    end

    create_table :integration_settings do |t|
      t.references :organization, null: false, foreign_key: true, index: { unique: true }
      t.string :xero_status, null: false, default: "not_configured"
      t.string :xero_tenant_name
      t.datetime :xero_connected_at
      t.datetime :xero_last_checked_at
      t.text :xero_notes
      t.timestamps
    end

    create_table :ai_settings do |t|
      t.references :organization, null: false, foreign_key: true, index: { unique: true }
      t.boolean :enabled, null: false, default: false
      t.boolean :drafting_enabled, null: false, default: false
      t.boolean :summaries_enabled, null: false, default: false
      t.boolean :analysis_enabled, null: false, default: false
      t.timestamps
    end

    create_table :compliance_settings do |t|
      t.references :organization, null: false, foreign_key: true, index: { unique: true }
      t.integer :governance_review_cycle_months, null: false, default: 12
      t.integer :warning_threshold_days, null: false, default: 30
      t.boolean :incorporated_societies_pack_enabled, null: false, default: true
      t.boolean :charities_pack_enabled, null: false, default: true
      t.timestamps
    end

    create_table :system_errors do |t|
      t.references :organization, foreign_key: true
      t.string :environment, null: false
      t.string :severity, null: false
      t.string :source_type
      t.bigint :source_id
      t.string :module_name, null: false
      t.string :error_class, null: false
      t.text :message, null: false
      t.text :backtrace_excerpt
      t.jsonb :context_json, null: false, default: {}
      t.string :fingerprint, null: false
      t.string :status, null: false, default: "open"
      t.datetime :first_seen_at, null: false
      t.datetime :last_seen_at, null: false
      t.integer :occurrences_count, null: false, default: 1
      t.timestamps
    end

    add_index :membership_classes, [ :organization_id, :code ], unique: true
    add_index :role_definitions, [ :organization_id, :code ], unique: true
    add_index :groups, [ :organization_id, :code ], unique: true
    add_index :communication_templates, [ :organization_id, :kind ]
    add_index :system_errors, :fingerprint, unique: true
    add_index :system_errors, [ :status, :severity ]
    add_index :system_errors, :module_name
    add_index :system_errors, [ :organization_id, :last_seen_at ]

    backfill_membership_classes
    backfill_role_definitions
    backfill_groups
    backfill_communication_templates
    backfill_organization_settings
  end

  def down
    remove_index :system_errors, [ :organization_id, :last_seen_at ]
    remove_index :system_errors, :module_name
    remove_index :system_errors, [ :status, :severity ]
    remove_index :system_errors, :fingerprint
    remove_index :communication_templates, [ :organization_id, :kind ]
    remove_index :groups, [ :organization_id, :code ]
    remove_index :role_definitions, [ :organization_id, :code ]
    remove_index :membership_classes, [ :organization_id, :code ]

    drop_table :system_errors
    drop_table :compliance_settings
    drop_table :ai_settings
    drop_table :integration_settings
    drop_table :branding_settings
    drop_table :email_settings
    drop_table :communication_settings

    remove_column :communication_templates, :sort_order
    remove_column :communication_templates, :active
    remove_column :communication_templates, :kind

    remove_column :groups, :sort_order
    remove_column :groups, :kind
    remove_column :groups, :code

    remove_column :role_definitions, :appointable
    remove_column :role_definitions, :elected
    remove_column :role_definitions, :description
    remove_column :role_definitions, :code
    rename_column :role_definitions, :officer_role, :officer
    rename_column :role_definitions, :sort_order, :position

    remove_column :membership_classes, :system_default
    remove_column :membership_classes, :receives_publications
    remove_column :membership_classes, :eligible_for_office
    remove_column :membership_classes, :voting_rights
    remove_column :membership_classes, :code
    rename_column :membership_classes, :sort_order, :position

    remove_column :organizations, :postal_address
    remove_column :organizations, :primary_contact_phone
    remove_column :organizations, :primary_contact_email
    remove_column :organizations, :charities_registration_number
    remove_column :organizations, :incorporated_society_number
    remove_column :organizations, :balance_date
  end

  private
    def backfill_membership_classes
      MembershipClassRecord.reset_column_information

      MembershipClassRecord.find_each do |membership_class|
        code = membership_class.name.to_s.parameterize(separator: "_")

        membership_class.update_columns(
          code:,
          voting_rights: membership_class.name.to_s.downcase.include?("full"),
          eligible_for_office: membership_class.name.to_s.downcase.include?("full"),
          receives_publications: true,
          system_default: membership_class.name.to_s.downcase.include?("full")
        )
      end
    end

    def backfill_role_definitions
      RoleDefinitionRecord.reset_column_information

      RoleDefinitionRecord.find_each do |role_definition|
        canonical_kind = role_definition.canonical_kind == "local" ? nil : role_definition.canonical_kind

        role_definition.update_columns(
          code: role_definition.name.to_s.parameterize(separator: "_"),
          canonical_kind:,
          description: role_definition.description.presence || "#{role_definition.name} role",
          elected: role_definition.officer_role,
          appointable: true
        )
      end
    end

    def backfill_groups
      GroupRecord.reset_column_information

      GroupRecord.order(:name).each_with_index do |group, index|
        group.update_columns(
          code: group.name.to_s.parameterize(separator: "_"),
          kind: "working_group",
          sort_order: (index + 1) * 10
        )
      end
    end

    def backfill_communication_templates
      CommunicationTemplateRecord.reset_column_information

      CommunicationTemplateRecord.order(:name).each_with_index do |template, index|
        template.update_columns(
          kind: template.slug.to_s.parameterize(separator: "_"),
          sort_order: (index + 1) * 10
        )
      end
    end

    def backfill_organization_settings
      OrganizationRecord.find_each do |organization|
        CommunicationSettingRecord.create!(
          organization_id: organization.id,
          default_sender_name: organization.name,
          default_sender_email: organization.primary_contact_email,
          default_reply_to_email: organization.primary_contact_email,
          update_warning_threshold_days: 30
        )

        EmailSettingRecord.create!(organization_id: organization.id)
        BrandingSettingRecord.create!(
          organization_id: organization.id,
          display_label: organization.name,
          short_label: organization.name.to_s.first(18),
          publication_label: "Member update"
        )
        IntegrationSettingRecord.create!(organization_id: organization.id)
        AiSettingRecord.create!(organization_id: organization.id)
        ComplianceSettingRecord.create!(organization_id: organization.id)
      end
    end
end
