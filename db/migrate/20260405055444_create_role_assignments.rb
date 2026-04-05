class CreateRoleAssignments < ActiveRecord::Migration[8.1]
  def change
    create_table :role_assignments do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :role_definition, null: false, foreign_key: true
      t.references :member, null: false, foreign_key: true
      t.date :starts_on, null: false
      t.date :ends_on
      t.text :notes

      t.timestamps
    end
  end
end
