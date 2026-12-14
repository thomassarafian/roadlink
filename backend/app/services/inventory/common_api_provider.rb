module Inventory
  class CommonApiProvider
    def initialize(client: CommonApi::Client.new, breaker: CircuitBreaker.new("common_api"))
      @client = client
      @breaker = breaker
    end

    def name = "common_api"

    def unavailable_seats(trip)
      payload = @breaker.call { @client.journey_availability(trip.external_ref) }
      # Seats sold on our side but not yet synchronised upstream stay unavailable.
      (CommonApi::Mapper.unavailable_seats(payload) | trip.booked_seat_numbers)
    end

    def reserve(booking)
      payload = CommonApi::Mapper.reservation_payload(booking)
      response = @breaker.call do
        @client.create_reservation(payload, idempotency_key: "roadlink-#{booking.reference}")
      end
      response.fetch("reservation_id")
    end

    def cancel(booking)
      @breaker.call { @client.cancel_reservation(booking.inventory_ref) } if booking.inventory_ref.present?
      true
    end
  end
end
