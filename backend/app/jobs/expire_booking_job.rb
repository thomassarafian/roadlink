class ExpireBookingJob < ApplicationJob
  queue_as :default

  def perform(booking_id)
    booking = Booking.find_by(id: booking_id)
    Bookings::Expire.call(booking) if booking
  end
end
