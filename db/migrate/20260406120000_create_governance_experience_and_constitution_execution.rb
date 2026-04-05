class CreateGovernanceExperienceAndConstitutionExecution < ActiveRecord::Migration[8.1]
  def change
    change_table :groups, bulk: true do |table|
      table.boolean :subcommittee, default: false, null: false
    end

    change_table :members, bulk: true do |table|
      table.string :financial_status, default: "financial", null: false
      table.date :financial_status_updated_on
    end

    change_table :meetings, bulk: true do |table|
      table.references :group, foreign_key: true
      table.string :meeting_kind, default: "committee", null: false
      table.integer :quorum_override
    end

    change_table :decisions, bulk: true do |table|
      table.references :group, foreign_key: true
      table.boolean :requires_general_meeting, default: false, null: false
    end

    change_table :action_items, bulk: true do |table|
      table.references :group, foreign_key: true
    end

    change_table :minute_entries, bulk: true do |table|
      table.string :section_type, default: "discussion", null: false
    end

    change_table :compliance_settings, bulk: true do |table|
      table.integer :committee_meeting_frequency_days, default: 60, null: false
      table.integer :committee_quorum_count, default: 3, null: false
      table.integer :general_meeting_quorum_count, default: 10, null: false
      table.boolean :financial_membership_required_for_voting, default: true, null: false
      table.boolean :financial_membership_required_for_office, default: true, null: false
    end

    create_table :agenda_items do |table|
      table.references :meeting, null: false, foreign_key: true
      table.string :title, null: false
      table.text :description
      table.integer :position, null: false, default: 1
      table.references :linked, polymorphic: true

      table.timestamps
    end

    add_index :agenda_items, [ :meeting_id, :position ]

    create_table :agm_checklists do |table|
      table.references :meeting, null: false, foreign_key: true, index: { unique: true }
      table.boolean :annual_report_attached, default: false, null: false
      table.boolean :financial_statements_attached, default: false, null: false
      table.boolean :conflicts_summary_generated, default: false, null: false

      table.timestamps
    end

    create_table :meeting_attendances do |table|
      table.references :organization, null: false, foreign_key: true
      table.references :meeting, null: false, foreign_key: true
      table.references :member, null: false, foreign_key: true
      table.references :proxy_for_member, foreign_key: { to_table: :members }
      table.boolean :present, default: true, null: false
      table.text :notes

      table.timestamps
    end

    add_index :meeting_attendances, [ :meeting_id, :member_id ], unique: true
    add_index :meeting_attendances, [ :meeting_id, :proxy_for_member_id ], unique: true, where: "proxy_for_member_id IS NOT NULL", name: "index_meeting_attendances_on_meeting_and_proxy_for_member"

    create_table :information_requests do |table|
      table.references :organization, null: false, foreign_key: true
      table.references :member, null: false, foreign_key: true
      table.text :request_text, null: false
      table.string :status, null: false, default: "submitted"
      table.text :response
      table.datetime :responded_at

      table.timestamps
    end
  end
end
