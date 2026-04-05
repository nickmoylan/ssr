class CreateMembers < ActiveRecord::Migration[8.1]
  def change
    create_table :members do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :first_name, null: false
      t.string :last_name, null: false
      t.string :email, null: false
      t.string :phone
      t.string :status, null: false
      t.string :password_digest
      t.text :notes

      t.timestamps
    end

    add_index :members, [ :organization_id, :email ], unique: true
  end
end
