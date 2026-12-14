class CreatePassengers < ActiveRecord::Migration[8.1]
  def change
    create_table :passengers do |t|
      t.references :booking, null: false, foreign_key: { on_delete: :cascade }
      t.references :trip, null: false, foreign_key: true
      t.string :full_name, null: false
      t.string :seat_number, null: false
      # Denormalized flag so a partial unique index can guarantee no double booking
      t.boolean :active, null: false, default: true
      t.timestamps
    end
    add_index :passengers, %i[trip_id seat_number], unique: true, where: "active",
              name: "index_passengers_unique_active_seat"
  end
end
