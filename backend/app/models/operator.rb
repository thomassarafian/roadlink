# A bus company selling seats on the platform.
# `inventory_source` tells which backend owns its seat inventory while the
# migration to the group Common API is in progress.
class Operator < ApplicationRecord
  INVENTORY_SOURCES = %w[legacy common_api].freeze

  has_many :trips, dependent: :restrict_with_error

  validates :name, presence: true
  validates :code, presence: true, uniqueness: true
  validates :inventory_source, inclusion: { in: INVENTORY_SOURCES }

  def common_api? = inventory_source == "common_api"
end
