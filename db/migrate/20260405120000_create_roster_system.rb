class CreateRosterSystem < ActiveRecord::Migration[8.1]
  def change
    create_table :operational_role_definitions do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :name, null: false
      t.string :code, null: false
      t.text :description
      t.boolean :active, null: false, default: true
      t.integer :sort_order, null: false, default: 0
      t.timestamps
    end

    add_index :operational_role_definitions, [ :organization_id, :name ], unique: true
    add_index :operational_role_definitions, [ :organization_id, :code ], unique: true

    create_table :operational_events do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :group, foreign_key: true
      t.string :title, null: false
      t.string :event_type, null: false
      t.datetime :starts_at, null: false
      t.datetime :ends_at, null: false
      t.string :status, null: false, default: "draft"
      t.text :notes
      t.datetime :availability_requested_at
      t.datetime :assignment_notifications_sent_at
      t.datetime :reminder_sent_at
      t.timestamps
    end

    add_index :operational_events, [ :organization_id, :starts_at ]
    add_index :operational_events, [ :organization_id, :status ]

    create_table :operational_requirements do |t|
      t.references :operational_event, null: false, foreign_key: true
      t.references :operational_role_definition, null: false, foreign_key: true
      t.integer :required_count, null: false, default: 1
      t.timestamps
    end

    add_index :operational_requirements, [ :operational_event_id, :operational_role_definition_id ], unique: true, name: "index_operational_requirements_unique_role_per_event"

    create_table :availability_responses do |t|
      t.references :operational_event, null: false, foreign_key: true
      t.references :member, null: false, foreign_key: true
      t.string :status, null: false
      t.text :notes
      t.datetime :responded_at
      t.timestamps
    end

    add_index :availability_responses, [ :operational_event_id, :member_id ], unique: true, name: "index_availability_responses_unique_member_per_event"

    create_table :roster_assignments do |t|
      t.references :operational_event, null: false, foreign_key: true
      t.references :operational_role_definition, null: false, foreign_key: true
      t.references :member, null: false, foreign_key: true
      t.string :status, null: false, default: "assigned"
      t.datetime :assigned_at
      t.datetime :responded_at
      t.text :note
      t.timestamps
    end

    add_index :roster_assignments, [ :operational_event_id, :operational_role_definition_id, :member_id ], unique: true, name: "index_roster_assignments_unique_member_role_per_event"
  end
end
