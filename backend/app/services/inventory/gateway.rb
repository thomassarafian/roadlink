module Inventory
  # Chooses the inventory backend for a trip during the migration to the
  # group Common API.
  #
  #  * operator.inventory_source == "legacy"      -> LegacyProvider
  #  * operator.inventory_source == "common_api"  -> CommonApiProvider, if the
  #    `common_api_inventory` flag is on for this user / market
  #
  # Reads fall back to the legacy provider when the Common API is down (a slightly
  # stale seat map is acceptable). Writes never fall back: a reservation must be
  # recorded by the system that owns the inventory.
  class Gateway
    FLAG = "common_api_inventory".freeze
    SHADOW_FLAG = "common_api_shadow_reads".freeze

    def self.for(trip, user: nil)
      new(trip, user:)
    end

    def initialize(trip, user: nil, legacy: LegacyProvider.new, common_api: nil)
      @trip = trip
      @user = user
      @legacy = legacy
      @common_api = common_api
    end

    def provider
      @provider ||= use_common_api? ? common_api : @legacy
    end

    def unavailable_seats
      seats = provider.unavailable_seats(@trip)
      schedule_shadow_comparison if provider == @legacy && shadow_reads?
      seats
    rescue UnavailableError, CircuitBreaker::OpenError => e
      raise if provider == @legacy

      Rails.logger.warn(event: "inventory_read_fallback", trip_id: @trip.id, error: e.message)
      @legacy.unavailable_seats(@trip)
    end

    def reserve(booking) = provider.reserve(booking)
    def cancel(booking) = provider.cancel(booking)

    private

    def common_api
      @common_api ||= CommonApiProvider.new
    end

    def market = @trip.origin.country_code

    def use_common_api?
      @trip.operator.common_api? && @trip.external_ref.present? &&
        FeatureFlag.enabled?(FLAG, actor: @user&.id, market:)
    end

    def shadow_reads?
      @trip.operator.common_api? && @trip.external_ref.present? &&
        FeatureFlag.enabled?(SHADOW_FLAG, actor: @user&.id, market:)
    end

    def schedule_shadow_comparison
      InventoryShadowCompareJob.perform_later(@trip.id)
    end
  end
end
