# Shadow reads: while legacy is still primary, ask the Common API for the same
# data and log divergences. This de-risks the migration before switching traffic.
class InventoryShadowCompareJob < ApplicationJob
  queue_as :low
  discard_on ActiveRecord::RecordNotFound

  def perform(trip_id, common_api: Inventory::CommonApiProvider.new)
    trip = Trip.find(trip_id)
    legacy = Inventory::LegacyProvider.new.unavailable_seats(trip).sort
    remote = common_api.unavailable_seats(trip).sort

    if legacy == remote
      Rails.logger.info(event: "inventory_shadow_match", trip_id:)
    else
      Rails.logger.warn(event: "inventory_shadow_mismatch", trip_id:,
                        only_legacy: legacy - remote, only_common_api: remote - legacy)
    end
  rescue Inventory::Error, CircuitBreaker::OpenError => e
    Rails.logger.warn(event: "inventory_shadow_error", trip_id:, error: e.message)
  end
end
