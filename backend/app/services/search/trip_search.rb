module Search
  # Trip search with a two-level strategy:
  #  * the timetable (which trips exist) is cached in Redis — it rarely changes;
  #  * seat availability is computed live with one aggregated SQL query.
  # The cache is invalidated by bumping a catalog version whenever a trip changes.
  class TripSearch
    CACHE_TTL = 5.minutes
    SORTS = %w[departure price duration].freeze

    Params = Data.define(:origin, :destination, :date, :passengers, :sort)

    def self.catalog_version
      Rails.cache.fetch("catalog_version") { Time.current.to_i }
    end

    def self.bump_catalog_version!
      Rails.cache.write("catalog_version", Time.current.to_f.to_s)
    end

    def initialize(origin:, destination:, date:, passengers: 1, sort: "departure")
      @params = Params.new(origin:, destination:, date: Date.parse(date.to_s),
                           passengers: passengers.to_i.clamp(1, Bookings::Create::MAX_PASSENGERS),
                           sort: SORTS.include?(sort) ? sort : "departure")
    rescue Date::Error
      raise ArgumentError, "invalid date"
    end

    def call
      trip_ids = Rails.cache.fetch(cache_key, expires_in: CACHE_TTL) { timetable_ids }
      trips = Trip.includes(:operator, :origin, :destination).where(id: trip_ids).bookable.to_a
      booked = Passenger.where(trip_id: trip_ids, active: true).group(:trip_id).count

      trips
        .map { |trip| [ trip, trip.capacity - booked.fetch(trip.id, 0) ] }
        .select { |_, available| available >= @params.passengers }
        .sort_by { |trip, _| sort_value(trip) }
    end

    private

    def timetable_ids
      origin = Station.find_by!(code: @params.origin)
      destination = Station.find_by!(code: @params.destination)
      zone = ActiveSupport::TimeZone[origin.time_zone]
      day = zone.local(@params.date.year, @params.date.month, @params.date.day).all_day

      Trip.where(origin:, destination:, departs_at: day, status: "scheduled").pluck(:id)
    end

    def sort_value(trip)
      case @params.sort
      when "price" then [ trip.price_cents, trip.departs_at ]
      when "duration" then [ trip.duration_minutes, trip.departs_at ]
      else [ trip.departs_at ]
      end
    end

    def cache_key
      [ "trip_search", self.class.catalog_version, @params.origin, @params.destination, @params.date.iso8601 ].join(":")
    end
  end
end
