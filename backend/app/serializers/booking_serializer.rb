class BookingSerializer
  def initialize(booking) = @booking = booking

  def as_json(*)
    {
      reference: @booking.reference,
      status: @booking.status,
      total: { cents: @booking.total_cents, currency: @booking.currency },
      expires_at: @booking.expires_at&.iso8601,
      confirmed_at: @booking.confirmed_at&.iso8601,
      cancelled_at: @booking.cancelled_at&.iso8601,
      refundable: @booking.refundable?,
      trip: TripSerializer.new(@booking.trip).as_json,
      passengers: @booking.passengers.map { |p| { full_name: p.full_name, seat_number: p.seat_number } }
    }
  end
end
