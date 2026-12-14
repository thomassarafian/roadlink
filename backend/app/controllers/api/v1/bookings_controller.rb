module Api
  module V1
    class BookingsController < ApplicationController
      before_action :authenticate!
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
          passengers: params.require(:passengers).map { |p| p.permit(:full_name, :seat_number) },
          idempotency_key: request.headers["Idempotency-Key"]
        )
        render json: BookingSerializer.new(booking).as_json, status: :created
      end

      def confirm
        booking = Bookings::Confirm.call(booking: @booking, payment_token: params.require(:payment_token))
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
