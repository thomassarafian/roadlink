class CreateTrips < ActiveRecord::Migration[8.1]
  def change
    create_table :trips do |t|
      t.references :operator, null: false, foreign_key: true
      t.references :origin, null: false, foreign_key: { to_table: :stations }
      t.references :destination, null: false, foreign_key: { to_table: :stations }
      t.string :external_ref
      t.datetime :departs_at, null: false
      t.datetime :arrives_at, null: false
      t.integer :price_cents, null: false
      t.string :currency, null: false, default: "EUR", limit: 3
      t.integer :seat_rows, null: false, default: 12
      t.integer :seats_per_row, null: false, default: 4
      t.string :status, null: false, default: "scheduled"
      t.jsonb :amenities, null: false, default: []
      t.integer :lock_version, null: false, default: 0
      t.timestamps
    end
    add_index :trips, %i[origin_id destination_id departs_at]
    add_index :trips, %i[operator_id external_ref], unique: true, where: "external_ref IS NOT NULL"
    add_check_constraint :trips, "arrives_at > departs_at", name: "trips_arrival_after_departure"
    add_check_constraint :trips, "price_cents >= 0", name: "trips_price_positive"
  end
end
