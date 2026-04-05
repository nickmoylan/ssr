class CreateStatutoryComplianceWorkflows < ActiveRecord::Migration[8.1]
  class OrganizationRecord < ActiveRecord::Base
    self.table_name = "organizations"

    has_many :members, class_name: "CreateStatutoryComplianceWorkflows::MemberRecord", foreign_key: :organization_id
  end

  class MemberRecord < ActiveRecord::Base
    self.table_name = "members"
  end

  class RegisteredOfficeRecordRecord < ActiveRecord::Base
    self.table_name = "registered_office_records"
  end

  class ContactPersonRecordRecord < ActiveRecord::Base
    self.table_name = "contact_person_records"
  end

  class OfficerAppointmentRecord < ActiveRecord::Base
    self.table_name = "officer_appointments"
  end

  def up
    change_table :compliance_settings, bulk: true do |t|
      t.integer :filing_warning_threshold_days, null: false, default: 30
      t.integer :default_reminder_window_days, null: false, default: 7
      t.integer :dispute_step_warning_days, null: false, default: 5
      t.integer :officer_compliance_warning_days, null: false, default: 14
    end

    change_table :officer_appointments, bulk: true do |t|
      t.date :consent_on
      t.date :qualification_certified_on
      t.string :status, null: false, default: "active"
      t.string :qualification_status, null: false, default: "pending"
      t.date :disqualification_checked_on
      t.text :eligibility_notes
      t.datetime :compliance_reminder_sent_at
    end

    create_table :disputes do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :title, null: false
      t.text :summary
      t.string :status, null: false, default: "draft"
      t.datetime :opened_at, null: false
      t.datetime :closed_at
      t.references :created_by, null: false, foreign_key: { to_table: :members }
      t.string :source_type
      t.bigint :source_id
      t.datetime :last_reminder_sent_at
      t.timestamps
    end
    add_index :disputes, [ :source_type, :source_id ]

    create_table :dispute_parties do |t|
      t.references :dispute, null: false, foreign_key: true
      t.string :party_type
      t.bigint :party_id
      t.string :role_in_dispute, null: false
      t.string :full_name
      t.string :email
      t.datetime :notified_at
      t.datetime :responded_at
      t.timestamps
    end
    add_index :dispute_parties, [ :party_type, :party_id ]

    create_table :dispute_steps do |t|
      t.references :dispute, null: false, foreign_key: true
      t.string :step_type, null: false
      t.string :title, null: false
      t.text :description
      t.date :due_on
      t.datetime :completed_at
      t.string :status, null: false, default: "pending"
      t.references :created_by, null: false, foreign_key: { to_table: :members }
      t.datetime :last_reminder_sent_at
      t.timestamps
    end

    create_table :dispute_decisions do |t|
      t.references :dispute, null: false, foreign_key: true, index: { unique: true }
      t.references :decided_by, foreign_key: { to_table: :members }
      t.datetime :decided_at
      t.string :outcome, null: false
      t.text :rationale
      t.text :notes
      t.timestamps
    end

    create_table :interest_disclosures do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :member, null: false, foreign_key: true
      t.string :title, null: false
      t.text :description
      t.string :interest_type, null: false
      t.date :disclosed_on, null: false
      t.boolean :active, null: false, default: true
      t.text :notes
      t.timestamps
    end

    create_table :interest_register_entries do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :interest_disclosure, null: false, foreign_key: true
      t.string :related_type
      t.bigint :related_id
      t.text :action_taken
      t.boolean :recusal_required, null: false, default: false
      t.boolean :recusal_recorded, null: false, default: false
      t.timestamps
    end
    add_index :interest_register_entries, [ :related_type, :related_id ]

    create_table :registered_office_records do |t|
      t.references :organization, null: false, foreign_key: true
      t.text :address, null: false
      t.date :effective_on, null: false
      t.date :ended_on
      t.references :created_by, foreign_key: { to_table: :members }
      t.timestamps
    end

    create_table :contact_person_records do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :member, foreign_key: true
      t.string :full_name, null: false
      t.string :email, null: false
      t.string :phone
      t.text :address
      t.date :effective_on, null: false
      t.date :ended_on
      t.references :created_by, foreign_key: { to_table: :members }
      t.timestamps
    end

    create_table :regulatory_filings do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :filing_type, null: false
      t.date :period_start, null: false
      t.date :period_end, null: false
      t.date :due_on, null: false
      t.date :submitted_on
      t.string :status, null: false, default: "upcoming"
      t.string :reference_number
      t.text :notes
      t.datetime :last_reminder_sent_at
      t.timestamps
    end

    create_table :financial_statement_records do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :regulatory_filing, foreign_key: true, index: { unique: true }
      t.date :period_start, null: false
      t.date :period_end, null: false
      t.date :prepared_on
      t.date :reviewed_on
      t.references :attached_document, foreign_key: { to_table: :documents }
      t.string :status, null: false, default: "upcoming"
      t.text :notes
      t.timestamps
    end

    create_table :annual_return_records do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :regulatory_filing, foreign_key: true, index: { unique: true }
      t.date :period_start, null: false
      t.date :period_end, null: false
      t.date :due_on, null: false
      t.date :submitted_on
      t.references :attached_document, foreign_key: { to_table: :documents }
      t.string :status, null: false, default: "upcoming"
      t.text :notes
      t.timestamps
    end

    OfficerAppointmentRecord.update_all(status: "active", qualification_status: "pending")

    OrganizationRecord.find_each do |organization|
      creator = organization.members.order(:id).first

      if organization.postal_address.present?
        RegisteredOfficeRecordRecord.find_or_create_by!(
          organization_id: organization.id,
          effective_on: Date.current
        ) do |record|
          record.address = organization.postal_address
          record.created_by_id = creator&.id
        end
      end

      if organization.primary_contact_email.present?
        ContactPersonRecordRecord.find_or_create_by!(
          organization_id: organization.id,
          effective_on: Date.current,
          email: organization.primary_contact_email
        ) do |record|
          record.member_id = creator&.id
          record.full_name = [ creator&.first_name, creator&.last_name ].compact.join(" ").presence || organization.name
          record.phone = organization.primary_contact_phone
          record.address = organization.postal_address
          record.created_by_id = creator&.id
        end
      end
    end
  end

  def down
    drop_table :annual_return_records
    drop_table :financial_statement_records
    drop_table :regulatory_filings
    drop_table :contact_person_records
    drop_table :registered_office_records
    drop_table :interest_register_entries
    drop_table :interest_disclosures
    drop_table :dispute_decisions
    drop_table :dispute_steps
    drop_table :dispute_parties
    drop_table :disputes

    change_table :officer_appointments, bulk: true do |t|
      t.remove :consent_on
      t.remove :qualification_certified_on
      t.remove :status
      t.remove :qualification_status
      t.remove :disqualification_checked_on
      t.remove :eligibility_notes
      t.remove :compliance_reminder_sent_at
    end

    change_table :compliance_settings, bulk: true do |t|
      t.remove :filing_warning_threshold_days
      t.remove :default_reminder_window_days
      t.remove :dispute_step_warning_days
      t.remove :officer_compliance_warning_days
    end
  end
end
