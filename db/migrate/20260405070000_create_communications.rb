class CreateCommunications < ActiveRecord::Migration[8.1]
  def change
    create_table :communication_templates do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :name, null: false
      t.string :slug, null: false
      t.string :subject, null: false
      t.text :body, null: false
      t.timestamps
    end

    add_index :communication_templates, [ :organization_id, :slug ], unique: true
    add_index :communication_templates, [ :organization_id, :name ], unique: true

    create_table :updates do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :communication_template, foreign_key: true
      t.references :publisher, foreign_key: { to_table: :members }
      t.string :title, null: false
      t.string :subject, null: false
      t.text :body, null: false
      t.string :status, null: false
      t.string :delivery_channel, null: false
      t.datetime :published_at
      t.timestamps
    end

    add_index :updates, [ :organization_id, :status ]
    add_index :updates, [ :organization_id, :published_at ]

    create_table :update_audiences do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :update, null: false, foreign_key: true
      t.references :group, foreign_key: true
      t.string :kind, null: false
      t.timestamps
    end

    add_index :update_audiences, [ :update_id, :kind, :group_id ], unique: true

    create_table :update_deliveries do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :update, null: false, foreign_key: true
      t.references :member, null: false, foreign_key: true
      t.string :email, null: false
      t.string :status, null: false
      t.datetime :sent_at
      t.text :error_message
      t.timestamps
    end

    add_index :update_deliveries, [ :update_id, :member_id ], unique: true
    add_index :update_deliveries, [ :organization_id, :status ]
  end
end
