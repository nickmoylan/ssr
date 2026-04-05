class CreateRoleDefinitions < ActiveRecord::Migration[8.1]
  def change
    create_table :role_definitions do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :name, null: false
      t.string :canonical_kind, null: false
      t.string :category, null: false
      t.boolean :officer, null: false, default: false
      t.integer :position, null: false, default: 0
      t.boolean :active, null: false, default: true

      t.timestamps
    end

    add_index :role_definitions, [ :organization_id, :name ], unique: true
  end
end
