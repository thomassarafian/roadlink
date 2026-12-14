# Would send the e-ticket (email / push). Kept as a job so the confirmation
# request stays fast and the notification can be retried independently.
class BookingConfirmedJob < ApplicationJob
  queue_as :default
  retry_on StandardError, wait: :polynomially_longer, attempts: 5

  def perform(booking_id)
    booking = Booking.includes(:user, trip: %i[origin destination]).find(booking_id)
    Rails.logger.info(event: "eticket_sent", booking: booking.reference, user_id: booking.user_id)
  end
end
