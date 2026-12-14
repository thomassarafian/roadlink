class CreateBookings < ActiveRecord::Migration[8.1]
  def change
    create_table :bookings do |t|
      t.references :user, null: false, foreign_key: true
      t.references :trip, null: false, foreign_key: true
      t.string :reference, null: false
      t.string :status, null: false, default: "pending"
      t.integer :total_cents, null: false
      t.string :currency, null: false, limit: 3
      t.string :idempotency_key
      t.datetime :expires_at
      t.datetime :confirmed_at
      t.datetime :cancelled_at
      t.string :payment_ref
      t.string :inventory_provider
      t.string :inventory_ref
      t.timestamps
    end
    add_index :bookings, :reference, unique: true
    add_index :bookings, %i[user_id idempotency_key], unique: true, where: "idempotency_key IS NOT NULL"
    add_index :bookings, %i[status expires_at]
  end
end
