class CreateGroupMemberships < ActiveRecord::Migration[8.1]
  def change
    create_table :group_memberships do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :group, null: false, foreign_key: true
      t.references :member, null: false, foreign_key: true
      t.string :title

      t.timestamps
    end

    add_index :group_memberships, [ :group_id, :member_id ], unique: true
  end
end
