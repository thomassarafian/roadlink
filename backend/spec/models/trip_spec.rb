require "rails_helper"

RSpec.describe Trip do
  it "builds a seat map from rows and seats per row" do
    trip = build(:trip, seat_rows: 2, seats_per_row: 3)
    expect(trip.seat_numbers).to eq(%w[1A 1B 1C 2A 2B 2C])
    expect(trip.capacity).to eq(6)
  end

  it "rejects an arrival before departure" do
    trip = build(:trip, departs_at: 1.day.from_now, arrives_at: 1.day.from_now - 1.hour)
    expect(trip).not_to be_valid
    expect(trip.errors[:arrives_at]).to be_present
  end

  it "rejects identical origin and destination" do
    station = create(:station)
    expect(build(:trip, origin: station, destination: station)).not_to be_valid
  end

  it "is not bookable once departed" do
    trip = build(:trip, departs_at: 1.hour.ago, arrives_at: 1.hour.from_now)
    expect(trip).not_to be_bookable
  end
end
