module Bookings
  class Cancel
    def self.call(...) = new(...).call

    def initialize(booking:, payments: Payments::FakeGateway.new)
      @booking = booking
      @payments = payments
    end

    def call
      @booking.with_lock do
        raise Error.new(:booking_not_cancellable) unless @booking.pending? || @booking.confirmed?

        if @booking.confirmed?
          Inventory::Gateway.for(@booking.trip, user: @booking.user).cancel(@booking)
          @payments.refund(@booking.payment_ref) if @booking.refundable?
        end

        @booking.release_seats!
        @booking.update!(status: "cancelled", cancelled_at: Time.current)
      end

      SeatHold.new(@booking.trip_id).release(@booking.passengers.map(&:seat_number), owner: @booking.reference)
      @booking
    end
  end
end
