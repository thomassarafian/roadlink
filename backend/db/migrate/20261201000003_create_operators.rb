class CreateOperators < ActiveRecord::Migration[8.1]
  def change
    create_table :operators do |t|
      t.string :name, null: false
      t.string :code, null: false
      t.string :inventory_source, null: false, default: "legacy"
      t.timestamps
    end
    add_index :operators, :code, unique: true
  end
end
