class CreateGovernanceCaptureAndNotifications < ActiveRecord::Migration[8.1]
  def change
    create_table :capture_sessions do |table|
      table.references :organization, null: false, foreign_key: true
      table.references :meeting, foreign_key: true
      table.references :created_by, null: false, foreign_key: { to_table: :members }
      table.string :title, null: false
      table.string :status, null: false, default: "draft"
      table.string :sync_token
      table.string :device_label
      table.text :draft_notes
      table.datetime :started_at, null: false
      table.datetime :ended_at
      table.datetime :last_synced_at

      table.timestamps
    end

    add_index :capture_sessions, :sync_token, unique: true

    create_table :meeting_inputs do |table|
      table.references :organization, null: false, foreign_key: true
      table.references :capture_session, null: false, foreign_key: true
      table.references :captured_by, null: false, foreign_key: { to_table: :members }
      table.string :input_kind, null: false, default: "note"
      table.text :content, null: false
      table.integer :position, null: false, default: 1
      table.datetime :captured_at, null: false

      table.timestamps
    end

    add_index :meeting_inputs, [ :capture_session_id, :position ]

    create_table :meeting_recordings do |table|
      table.references :organization, null: false, foreign_key: true
      table.references :capture_session, null: false, foreign_key: true
      table.references :uploaded_by, null: false, foreign_key: { to_table: :members }
      table.string :status, null: false, default: "saved"
      table.string :source_kind, null: false, default: "uploaded"
      table.integer :duration_seconds
      table.datetime :recorded_at
      table.datetime :uploaded_at
      table.text :error_message

      table.timestamps
    end

    create_table :meeting_transcripts do |table|
      table.references :organization, null: false, foreign_key: true
      table.references :capture_session, null: false, foreign_key: true
      table.references :meeting_recording, null: false, foreign_key: true
      table.string :status, null: false, default: "pending"
      table.string :provider_name
      table.text :content
      table.text :error_message
      table.integer :retry_count, null: false, default: 0
      table.datetime :transcribed_at
      table.jsonb :raw_payload_json, null: false, default: {}

      table.timestamps
    end

    create_table :minute_records do |table|
      table.references :organization, null: false, foreign_key: true
      table.references :meeting, null: false, foreign_key: true
      table.references :capture_session, foreign_key: true
      table.references :created_by, null: false, foreign_key: { to_table: :members }
      table.references :approved_by_meeting, foreign_key: { to_table: :meetings }
      table.references :approval_decision, foreign_key: { to_table: :decisions }
      table.references :corrected_from, foreign_key: { to_table: :minute_records }
      table.string :state, null: false, default: "draft"
      table.integer :version_number, null: false, default: 1
      table.string :title, null: false
      table.text :summary
      table.text :discussion_text
      table.text :decisions_text
      table.text :actions_text
      table.text :correction_reason
      table.datetime :circulated_at
      table.datetime :approved_at
      table.datetime :corrected_at
      table.jsonb :source_payload_json, null: false, default: {}

      table.timestamps
    end

    add_index :minute_records, [ :meeting_id, :version_number ], unique: true

    create_table :notifications do |table|
      table.references :organization, null: false, foreign_key: true
      table.references :user, null: false, foreign_key: { to_table: :members }
      table.string :notification_type, null: false
      table.text :message, null: false
      table.references :source, polymorphic: true
      table.datetime :read_at
      table.jsonb :metadata_json, null: false, default: {}

      table.timestamps
    end

    add_index :notifications, [ :user_id, :read_at ]
    add_index :notifications, [ :user_id, :notification_type ]
  end
end
