module Api
  module V1
    class TripsController < ApplicationController
      def search
        results = Search::TripSearch.new(
          origin: params.require(:origin), destination: params.require(:destination),
          date: params.require(:date), passengers: params.fetch(:passengers, 1), sort: params[:sort]
        ).call

        render json: {
          data: results.map { |trip, available| TripSerializer.new(trip, available_seats: available).as_json }
        }
      rescue ArgumentError
        render_error(:invalid_date, status: :bad_request)
      end

      def show
        trip = Trip.includes(:operator, :origin, :destination).find(params[:id])
        unavailable = Inventory::Gateway.for(trip).unavailable_seats
        held = SeatHold.new(trip.id).held_seats(trip.seat_numbers - unavailable)

        render json: TripSerializer.new(trip, available_seats: trip.capacity - unavailable.size - held.size)
                       .as_json.merge(seat_map: seat_map(trip, unavailable, held))
      end

      private

      def seat_map(trip, unavailable, held)
        trip.seat_numbers.map do |seat|
          state = if unavailable.include?(seat) then "booked"
          elsif held.include?(seat) then "held"
          else "available"
          end
          { seat:, state: }
        end
      end
    end
  end
end
