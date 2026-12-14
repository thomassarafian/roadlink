class TripSerializer
  def initialize(trip, available_seats: nil)
    @trip = trip
    @available_seats = available_seats
  end

  def as_json(*)
    {
      id: @trip.id,
      operator: { code: @trip.operator.code, name: @trip.operator.name },
      origin: StationSerializer.new(@trip.origin).as_json,
      destination: StationSerializer.new(@trip.destination).as_json,
      # Times are sent in UTC (ISO 8601); clients render them in the station's time zone.
      departs_at: @trip.departs_at.iso8601,
      arrives_at: @trip.arrives_at.iso8601,
      duration_minutes: @trip.duration_minutes,
      price: { cents: @trip.price_cents, currency: @trip.currency },
      amenities: @trip.amenities,
      capacity: @trip.capacity,
      available_seats: @available_seats,
      status: @trip.status
    }.compact
  end
end
