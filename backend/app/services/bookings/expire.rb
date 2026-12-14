module Bookings
  # Releases the seats of a booking that was never paid.
  class Expire
    def self.call(booking)
      booking.with_lock do
        return false unless booking.pending? && booking.expires_at <= Time.current

        booking.release_seats!
        booking.update!(status: "expired")
      end
      SeatHold.new(booking.trip_id).release(booking.passengers.map(&:seat_number), owner: booking.reference)
      true
    end
  end
end
