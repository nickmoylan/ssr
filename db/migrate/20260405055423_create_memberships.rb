class CreateMemberships < ActiveRecord::Migration[8.1]
  def change
    create_table :memberships do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :member, null: false, foreign_key: true
      t.references :membership_class, null: false, foreign_key: true
      t.date :starts_on, null: false
      t.date :ends_on
      t.string :status, null: false

      t.timestamps
    end
  end
end
