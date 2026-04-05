class CreateMembershipClasses < ActiveRecord::Migration[8.1]
  def change
    create_table :membership_classes do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :name, null: false
      t.text :description
      t.integer :position, null: false, default: 0
      t.boolean :active, null: false, default: true

      t.timestamps
    end

    add_index :membership_classes, [ :organization_id, :name ], unique: true
  end
end
