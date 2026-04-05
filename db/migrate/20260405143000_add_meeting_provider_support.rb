class AddMeetingProviderSupport < ActiveRecord::Migration[8.1]
  def change
    change_table :integration_settings do |t|
      t.string :zoom_status, null: false, default: "not_configured"
      t.datetime :zoom_connected_at
      t.datetime :zoom_last_checked_at
      t.text :zoom_notes
      t.string :teams_status, null: false, default: "not_configured"
      t.datetime :teams_connected_at
      t.datetime :teams_last_checked_at
      t.text :teams_notes
      t.string :default_meeting_provider, null: false, default: "zoom"
      t.boolean :zoom_launch_enabled, null: false, default: true
      t.boolean :teams_launch_enabled, null: false, default: true
    end

    create_table :meeting_links do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :linkable, polymorphic: true, null: false
      t.string :provider, null: false
      t.string :external_meeting_id
      t.string :title, null: false
      t.string :join_url, null: false
      t.string :host_url
      t.datetime :starts_at
      t.datetime :ends_at
      t.string :status, null: false, default: "active"
      t.references :created_by, null: false, foreign_key: { to_table: :members }
      t.jsonb :metadata_json, null: false, default: {}
      t.timestamps
    end

    add_index :meeting_links, %i[linkable_type linkable_id], unique: true
    add_index :meeting_links, %i[organization_id provider]
  end
end
