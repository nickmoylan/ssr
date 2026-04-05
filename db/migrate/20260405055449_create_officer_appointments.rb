class CreateOfficerAppointments < ActiveRecord::Migration[8.1]
  def change
    create_table :officer_appointments do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :role_definition, null: false, foreign_key: true
      t.references :member, null: false, foreign_key: true
      t.date :appointed_on, null: false
      t.date :term_started_on, null: false
      t.date :term_ended_on
      t.text :notes

      t.timestamps
    end
  end
end
