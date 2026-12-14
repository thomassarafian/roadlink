class CreateStations < ActiveRecord::Migration[8.1]
  def change
    create_table :stations do |t|
      t.string :code, null: false
      t.string :name, null: false
      t.string :city, null: false
      t.string :country_code, null: false, limit: 2
      t.string :time_zone, null: false
      t.decimal :latitude, precision: 9, scale: 6
      t.decimal :longitude, precision: 9, scale: 6
      t.timestamps
    end
    add_index :stations, :code, unique: true
    add_index :stations, :city
  end
end
