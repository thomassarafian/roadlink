require "rails_helper"

RSpec.describe SeatHold do
  subject(:hold) { described_class.new(42) }

  it "holds all seats atomically or none" do
    hold.acquire!(%w[1A], owner: "booking-1")

    expect { hold.acquire!(%w[1B 1A], owner: "booking-2") }.to raise_error(SeatHold::Conflict) { |e| expect(e.seats).to eq(%w[1A]) }
    expect(hold.held_seats(%w[1A 1B])).to eq(%w[1A]) # 1B was not held by the failed attempt
  end

  it "is re-entrant for the same owner" do
    hold.acquire!(%w[1A], owner: "booking-1")
    expect(hold.acquire!(%w[1A 1B], owner: "booking-1")).to be(true)
  end

  it "only releases seats owned by the caller" do
    hold.acquire!(%w[1A], owner: "booking-1")
    expect(hold.release(%w[1A], owner: "someone-else")).to eq(0)
    expect(hold.release(%w[1A], owner: "booking-1")).to eq(1)
    expect(hold.held_seats(%w[1A])).to be_empty
  end

  it "expires holds after the TTL" do
    hold.acquire!(%w[2A], owner: "booking-1", ttl: 0.05.seconds)
    sleep 0.1
    expect(hold.held_seats(%w[2A])).to be_empty
  end
end
