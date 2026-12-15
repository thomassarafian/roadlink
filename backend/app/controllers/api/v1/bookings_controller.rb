module Api
  module V1
    class BookingsController < ApplicationController
      before_action :authenticate!
      # Seat hoarding (holds are free) and card testing.
      rate_limit to: 10, within: 1.minute, only: :create, name: "create_booking",
                 by: -> { current_user.id }, with: :render_rate_limited
      rate_limit to: 10, within: 1.minute, only: :confirm, name: "confirm_booking",
                 by: -> { current_user.id }, with: :render_rate_limited
      before_action :load_booking, only: %i[show confirm cancel]

      def index
        bookings = current_user.bookings.includes(:passengers, trip: %i[operator origin destination])
                               .recent_first.limit(50)
        bookings = bookings.where(status: params[:status]) if Booking::STATUSES.include?(params[:status])
        render json: { data: bookings.map { |b| BookingSerializer.new(b).as_json } }
      end

      def show
        render json: BookingSerializer.new(@booking).as_json
      end

      # Idempotent thanks to the Idempotency-Key header: mobile clients on a flaky
      # connection can safely retry without creating duplicate bookings.
      def create
        trip = Trip.find(params.require(:trip_id))
        booking = Bookings::Create.call(
          user: current_user, trip:,
          passengers: params.expect(passengers: [ %i[full_name seat_number] ]),
          idempotency_key: request.headers["Idempotency-Key"]
        )
        render json: BookingSerializer.new(booking).as_json, status: :created
      end

      def confirm
        booking = Bookings::Confirm.call(booking: @booking, payment_token: params.expect(:payment_token))
        render json: BookingSerializer.new(booking).as_json
      end

      def cancel
        render json: BookingSerializer.new(Bookings::Cancel.call(booking: @booking)).as_json
      end

      private

      def load_booking
        @booking = current_user.bookings.includes(:passengers, trip: %i[operator origin destination])
                               .find_by!(reference: params[:id])
      end
    end
  end
end
