class CreateActionItems < ActiveRecord::Migration[8.1]
  def change
    create_table :action_items do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :meeting, foreign_key: true
      t.references :decision, foreign_key: true
      t.references :owner, null: false, foreign_key: { to_table: :members }
      t.string :title, null: false
      t.text :details
      t.string :status, null: false
      t.date :due_on, null: false
      t.date :completed_on

      t.timestamps
    end
  end
end
