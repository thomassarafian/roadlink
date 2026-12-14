module Inventory
  module CommonApi
    # HTTP client for the group "Common API" shared by every brand of the group.
    # Timeouts are short on purpose: the booking funnel must never hang on an
    # upstream; the circuit breaker in CommonApiProvider handles repeated failures.
    class Client
      def initialize(base_url: ENV.fetch("COMMON_API_URL", "https://common-api.example.internal"),
                     token: ENV.fetch("COMMON_API_TOKEN", "dev-token"),
                     adapter: Faraday.default_adapter)
        @connection = Faraday.new(url: base_url) do |f|
          f.request :json
          f.request :retry, max: 2, interval: 0.1, backoff_factor: 2,
                            methods: %i[get], exceptions: [ Faraday::TimeoutError, Faraday::ConnectionFailed ]
          # Order matters: raise_error must wrap json so error bodies are parsed.
          f.response :raise_error
          f.response :json
          f.headers["Authorization"] = "Bearer #{token}"
          f.headers["User-Agent"] = "roadlink-api"
          f.options.open_timeout = 1
          f.options.timeout = 3
          f.adapter adapter
        end
      end

      def journey_availability(journey_id)
        request { @connection.get("/v2/journeys/#{journey_id}/availability") }
      end

      def create_reservation(payload, idempotency_key:)
        request do
          @connection.post("/v2/reservations", payload) { |req| req.headers["Idempotency-Key"] = idempotency_key }
        end
      end

      def cancel_reservation(reservation_id)
        request { @connection.delete("/v2/reservations/#{reservation_id}") }
      end

      private

      def request
        yield.body
      rescue Faraday::ConflictError => e
        body = e.response&.dig(:body) || {}
        raise SeatsTakenError.new(Array(body["unavailable_seats"]).map { |label| Mapper.seat_from_label(label) })
      rescue Faraday::Error => e
        raise UnavailableError, "Common API error: #{e.class.name.demodulize} #{e.response&.dig(:status)}"
      end
    end
  end
end
