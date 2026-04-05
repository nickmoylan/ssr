class CreateDecisionApprovals < ActiveRecord::Migration[8.1]
  def change
    create_table :decision_approvals do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :decision, null: false, foreign_key: true
      t.references :approver, null: false, foreign_key: { to_table: :members }
      t.string :status, null: false
      t.datetime :decided_at
      t.text :comment

      t.timestamps
    end

    add_index :decision_approvals, [ :decision_id, :approver_id ], unique: true
  end
end
