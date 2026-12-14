require "rails_helper"

RSpec.describe Bookings::Create do
  let(:user) { create(:user) }
  let(:trip) { create(:trip, price_cents: 1500) }
  let(:passengers) { [ { full_name: "Ana", seat_number: "1A" }, { full_name: "Leo", seat_number: "1B" } ] }

  it "creates a pending booking, holds seats and schedules expiry" do
    booking = nil
    expect {
      booking = described_class.call(user:, trip:, passengers:)
    }.to have_enqueued_job(ExpireBookingJob)

    expect(booking).to be_pending
    expect(booking.total_cents).to eq(3000)
    expect(booking.passengers.pluck(:seat_number)).to match_array(%w[1A 1B])
    expect(SeatHold.new(trip.id).held_seats(%w[1A 1B 1C])).to eq(%w[1A 1B])
  end

  it "returns the same booking when replayed with the same idempotency key" do
    first = described_class.call(user:, trip:, passengers:, idempotency_key: "key-1")
    second = described_class.call(user:, trip:, passengers:, idempotency_key: "key-1")

    expect(second.id).to eq(first.id)
    expect(Booking.count).to eq(1)
  end

  it "rejects seats held by another customer" do
    described_class.call(user:, trip:, passengers: [ { full_name: "Ana", seat_number: "1A" } ])

    expect {
      described_class.call(user: create(:user), trip:, passengers: [ { full_name: "Bob", seat_number: "1A" } ])
    }.to raise_error(Bookings::Error) { |e| expect([ e.code, e.status ]).to eq([ :seats_unavailable, :conflict ]) }
  end

  it "relies on the database unique index when Redis lost the hold" do
    described_class.call(user:, trip:, passengers: [ { full_name: "Ana", seat_number: "1A" } ])
    RedisPool.with(&:flushdb)
    # Simulate a race: the availability check ran before the first booking committed.
    allow_any_instance_of(Inventory::LegacyProvider).to receive(:unavailable_seats).and_return([])

    expect {
      described_class.call(user: create(:user), trip:, passengers: [ { full_name: "Bob", seat_number: "1A" } ])
    }.to raise_error(Bookings::Error) { |e| expect(e.code).to eq(:seats_unavailable) }
    expect(Booking.count).to eq(1)
  end

  it "validates passengers and seats" do
    expect { described_class.call(user:, trip:, passengers: []) }
      .to raise_error(Bookings::Error) { |e| expect(e.code).to eq(:invalid_passenger_count) }
    expect { described_class.call(user:, trip:, passengers: [ { full_name: "A", seat_number: "9Z" } ]) }
      .to raise_error(Bookings::Error) { |e| expect(e.code).to eq(:unknown_seats) }
    expect { described_class.call(user:, trip:, passengers: passengers.map { |p| p.merge(seat_number: "1A") }) }
      .to raise_error(Bookings::Error) { |e| expect(e.code).to eq(:duplicate_seats) }
  end

  it "refuses trips that already left" do
    trip.update_columns(departs_at: 1.hour.ago, arrives_at: 2.hours.from_now)
    expect { described_class.call(user:, trip:, passengers:) }
      .to raise_error(Bookings::Error) { |e| expect(e.code).to eq(:trip_not_bookable) }
  end
end
