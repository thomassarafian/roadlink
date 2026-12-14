module Bookings
  # Creates a pending booking and holds its seats until payment.
  #
  # Concurrency strategy (two layers):
  #  1. Redis seat hold, atomic across all requested seats (fast rejection).
  #  2. PostgreSQL partial unique index on (trip_id, seat_number) WHERE active
  #     — the final guarantee, even if Redis was flushed.
  class Create
    MAX_PASSENGERS = 6

    def self.call(...) = new(...).call

    def initialize(user:, trip:, passengers:, idempotency_key: nil)
      @user = user
      @trip = trip
      @passengers = Array(passengers).map { |p| p.to_h.symbolize_keys.slice(:full_name, :seat_number) }
      @idempotency_key = idempotency_key.presence
    end

    def call
      existing = replay
      return existing if existing

      validate!
      booking = build_booking
      hold = SeatHold.new(@trip.id)
      hold.acquire!(seats, owner: booking.reference)

      begin
        persist!(booking)
      rescue StandardError
        hold.release(seats, owner: booking.reference)
        raise
      end

      ExpireBookingJob.set(wait_until: booking.expires_at).perform_later(booking.id)
      booking
    rescue SeatHold::Conflict => e
      raise Error.new(:seats_unavailable, status: :conflict, details: { seats: e.seats })
    end

    private

    def seats = @passengers.map { |p| p[:seat_number] }

    def replay
      return unless @idempotency_key

      @user.bookings.find_by(idempotency_key: @idempotency_key)
    end

    def validate!
      raise Error.new(:trip_not_bookable) unless @trip.bookable?
      raise Error.new(:invalid_passenger_count) unless @passengers.size.between?(1, MAX_PASSENGERS)
      raise Error.new(:duplicate_seats) if seats.uniq.size != seats.size

      unknown = seats - @trip.seat_numbers
      raise Error.new(:unknown_seats, details: { seats: unknown }) if unknown.any?

      taken = seats & Inventory::Gateway.for(@trip, user: @user).unavailable_seats
      raise Error.new(:seats_unavailable, status: :conflict, details: { seats: taken }) if taken.any?
    end

    def build_booking
      @user.bookings.new(
        trip: @trip,
        status: "pending",
        total_cents: @trip.price_cents * @passengers.size,
        currency: @trip.currency,
        idempotency_key: @idempotency_key,
        expires_at: Booking::HOLD_DURATION.from_now
      ).tap(&:validate) # assigns the reference used as the hold owner
    end

    def persist!(booking)
      Booking.transaction do
        booking.save!
        @passengers.each do |attrs|
          booking.passengers.create!(attrs.merge(trip: @trip))
        end
      end
    rescue ActiveRecord::RecordNotUnique
      raise Error.new(:seats_unavailable, status: :conflict, details: { seats: seats })
    rescue ActiveRecord::RecordInvalid => e
      raise Error.new(:invalid_booking, details: e.record.errors.to_hash)
    end
  end
end
