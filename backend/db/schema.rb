# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_14_000001) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "bookings", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "trip_id", null: false
    t.string "reference", null: false
    t.string "status", default: "pending", null: false
    t.integer "total_cents", null: false
    t.string "currency", limit: 3, null: false
    t.string "idempotency_key"
    t.datetime "expires_at"
    t.datetime "confirmed_at"
    t.datetime "cancelled_at"
    t.string "payment_ref"
    t.string "inventory_provider"
    t.string "inventory_ref"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["reference"], name: "index_bookings_on_reference", unique: true
    t.index ["status", "expires_at"], name: "index_bookings_on_status_and_expires_at"
    t.index ["trip_id"], name: "index_bookings_on_trip_id"
    t.index ["user_id", "idempotency_key"], name: "index_bookings_on_user_id_and_idempotency_key", unique: true, where: "(idempotency_key IS NOT NULL)"
    t.index ["user_id"], name: "index_bookings_on_user_id"
  end

  create_table "feature_flags", force: :cascade do |t|
    t.string "key", null: false
    t.boolean "enabled", default: false, null: false
    t.integer "rollout_percentage", default: 0, null: false
    t.jsonb "allowed_markets", default: [], null: false
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_feature_flags_on_key", unique: true
  end

  create_table "operators", force: :cascade do |t|
    t.string "name", null: false
    t.string "code", null: false
    t.string "inventory_source", default: "legacy", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_operators_on_code", unique: true
  end

  create_table "passengers", force: :cascade do |t|
    t.bigint "booking_id", null: false
    t.bigint "trip_id", null: false
    t.string "full_name", null: false
    t.string "seat_number", null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["booking_id"], name: "index_passengers_on_booking_id"
    t.index ["trip_id", "seat_number"], name: "index_passengers_unique_active_seat", unique: true, where: "active"
    t.index ["trip_id"], name: "index_passengers_on_trip_id"
  end

  create_table "stations", force: :cascade do |t|
    t.string "code", null: false
    t.string "name", null: false
    t.string "city", null: false
    t.string "country_code", limit: 2, null: false
    t.string "time_zone", null: false
    t.decimal "latitude", precision: 9, scale: 6
    t.decimal "longitude", precision: 9, scale: 6
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["city"], name: "index_stations_on_city"
    t.index ["code"], name: "index_stations_on_code", unique: true
  end

  create_table "trips", force: :cascade do |t|
    t.bigint "operator_id", null: false
    t.bigint "origin_id", null: false
    t.bigint "destination_id", null: false
    t.string "external_ref"
    t.datetime "departs_at", null: false
    t.datetime "arrives_at", null: false
    t.integer "price_cents", null: false
    t.string "currency", limit: 3, default: "EUR", null: false
    t.integer "seat_rows", default: 12, null: false
    t.integer "seats_per_row", default: 4, null: false
    t.string "status", default: "scheduled", null: false
    t.jsonb "amenities", default: [], null: false
    t.integer "lock_version", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["destination_id"], name: "index_trips_on_destination_id"
    t.index ["operator_id", "external_ref"], name: "index_trips_on_operator_id_and_external_ref", unique: true, where: "(external_ref IS NOT NULL)"
    t.index ["operator_id"], name: "index_trips_on_operator_id"
    t.index ["origin_id", "destination_id", "departs_at"], name: "index_trips_on_origin_id_and_destination_id_and_departs_at"
    t.index ["origin_id"], name: "index_trips_on_origin_id"
    t.check_constraint "arrives_at > departs_at", name: "trips_arrival_after_departure"
    t.check_constraint "price_cents >= 0", name: "trips_price_positive"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", null: false
    t.string "password_digest", null: false
    t.string "full_name", null: false
    t.string "locale", default: "en", null: false
    t.string "role", default: "customer", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "token_version", default: 0, null: false
    t.index "lower((email)::text)", name: "index_users_on_lower_email", unique: true
  end

  add_foreign_key "bookings", "trips"
  add_foreign_key "bookings", "users"
  add_foreign_key "passengers", "bookings", on_delete: :cascade
  add_foreign_key "passengers", "trips"
  add_foreign_key "trips", "operators"
  add_foreign_key "trips", "stations", column: "destination_id"
  add_foreign_key "trips", "stations", column: "origin_id"
end
