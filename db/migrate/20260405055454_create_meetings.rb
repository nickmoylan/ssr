class CreateMeetings < ActiveRecord::Migration[8.1]
  def change
    create_table :meetings do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :title, null: false
      t.date :held_on, null: false
      t.string :location
      t.string :status, null: false
      t.text :notes

      t.timestamps
    end
  end
end
