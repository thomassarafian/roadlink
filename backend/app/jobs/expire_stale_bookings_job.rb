# Safety net run by a Kubernetes CronJob: catches bookings whose scheduled
# ExpireBookingJob was lost (e.g. Redis flushed during an incident).
class ExpireStaleBookingsJob < ApplicationJob
  queue_as :low

  def perform
    count = 0
    Booking.expirable.find_each { |booking| count += 1 if Bookings::Expire.call(booking) }
    Rails.logger.info(event: "stale_bookings_expired", count:)
    count
  end
end
