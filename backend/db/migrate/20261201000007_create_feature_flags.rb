class CreateFeatureFlags < ActiveRecord::Migration[8.1]
  def change
    create_table :feature_flags do |t|
      t.string :key, null: false
      t.boolean :enabled, null: false, default: false
      # Percentage rollout (0-100) for progressive migrations
      t.integer :rollout_percentage, null: false, default: 0
      t.jsonb :allowed_markets, null: false, default: []
      t.text :description
      t.timestamps
    end
    add_index :feature_flags, :key, unique: true
  end
end
