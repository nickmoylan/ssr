class CreateMinuteEntries < ActiveRecord::Migration[8.1]
  def change
    create_table :minute_entries do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :meeting, null: false, foreign_key: true
      t.references :decision, foreign_key: true
      t.references :action_item, foreign_key: true
      t.integer :position, null: false
      t.text :content, null: false

      t.timestamps
    end
  end
end
