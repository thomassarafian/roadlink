module Inventory
  # Historical behaviour: our own PostgreSQL database owns the seat inventory.
  class LegacyProvider
    def name = "legacy"

    def unavailable_seats(trip)
      trip.booked_seat_numbers
    end

    def reserve(booking)
      "LEG-#{booking.reference}"
    end

    def cancel(_booking)
      true
    end
  end
end
