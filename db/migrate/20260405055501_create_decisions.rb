class CreateDecisions < ActiveRecord::Migration[8.1]
  def change
    create_table :decisions do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :meeting, foreign_key: true
      t.references :creator, null: false, foreign_key: { to_table: :members }
      t.string :title, null: false
      t.text :summary, null: false
      t.string :status, null: false
      t.date :proposed_on, null: false
      t.date :decided_on

      t.timestamps
    end
  end
end
