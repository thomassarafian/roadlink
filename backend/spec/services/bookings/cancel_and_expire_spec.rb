require "rails_helper"

RSpec.describe "Booking cancellation and expiry" do
  let(:trip) { create(:trip, departs_at: 5.days.from_now, arrives_at: 5.days.from_now + 3.hours) }
  let(:booking) { Bookings::Create.call(user: create(:user), trip:, passengers: [ { full_name: "Ana", seat_number: "2C" } ]) }

  it "frees the seat when a confirmed booking is cancelled and refunds it" do
    Bookings::Confirm.call(booking:, payment_token: "tok_visa")
    payments = instance_double(Payments::FakeGateway, refund: true)

    Bookings::Cancel.call(booking: booking.reload, payments:)

    expect(booking.reload).to be_cancelled
    expect(trip.booked_seat_numbers).to be_empty
    expect(payments).to have_received(:refund)
  end

  it "does not refund inside the 24h window" do
    trip.update_columns(departs_at: 10.hours.from_now, arrives_at: 14.hours.from_now)
    Bookings::Confirm.call(booking:, payment_token: "tok_visa")
    payments = instance_double(Payments::FakeGateway, refund: true)

    Bookings::Cancel.call(booking: booking.reload, payments:)
    expect(payments).not_to have_received(:refund)
  end

  it "expires unpaid bookings and makes their seats available again" do
    booking.update_columns(expires_at: 1.minute.ago)

    expect(ExpireStaleBookingsJob.perform_now).to eq(1)
    expect(booking.reload).to be_expired
    expect(trip.booked_seat_numbers).to be_empty
    expect(SeatHold.new(trip.id).held_seats(%w[2C])).to be_empty
  end

  it "leaves bookings that are still inside their hold" do
    booking
    expect(ExpireStaleBookingsJob.perform_now).to eq(0)
    expect(booking.reload).to be_pending
  end
end
