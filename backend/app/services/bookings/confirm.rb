module Bookings
  # Charges the customer then records the reservation with the inventory owner.
  # If the inventory rejects it, the charge is refunded (compensating action).
  class Confirm
    def self.call(...) = new(...).call

    def initialize(booking:, payment_token:, payments: Payments::FakeGateway.new)
      @booking = booking
      @payment_token = payment_token
      @payments = payments
    end

    def call
      @booking.with_lock do
        return @booking if @booking.confirmed?

        raise Error.new(:booking_not_pending) unless @booking.pending?
        raise Error.new(:booking_expired) if @booking.expires_at.past?

        payment_ref = charge!
        gateway = Inventory::Gateway.for(@booking.trip, user: @booking.user)
        inventory_ref = reserve!(gateway, payment_ref)

        @booking.update!(
          status: "confirmed", confirmed_at: Time.current, payment_ref:,
          inventory_provider: gateway.provider.name, inventory_ref:
        )
      end

      SeatHold.new(@booking.trip_id).release(@booking.passengers.map(&:seat_number), owner: @booking.reference)
      BookingConfirmedJob.perform_later(@booking.id)
      @booking
    end

    private

    def charge!
      @payments.charge(amount_cents: @booking.total_cents, currency: @booking.currency,
                       token: @payment_token, reference: @booking.reference)
    rescue Payments::Declined => e
      raise Error.new(:payment_declined, status: :payment_required, details: { reason: e.message })
    end

    def reserve!(gateway, payment_ref)
      gateway.reserve(@booking)
    rescue Inventory::Error, CircuitBreaker::OpenError => e
      @payments.refund(payment_ref)
      Rails.logger.error(event: "inventory_reserve_failed", booking: @booking.reference, error: e.message)
      raise Error.new(:inventory_unavailable, status: :service_unavailable)
    end
  end
end
