require "rails_helper"

RSpec.describe "Trips API" do
  let(:paris) { create(:station, code: "PARBER") }
  let(:lyon) { create(:station, code: "LYSPD") }
  let(:date) { 3.days.from_now.to_date }

  def at(hour) = ActiveSupport::TimeZone["Europe/Paris"].local(date.year, date.month, date.day, hour)

  let!(:early) { create(:trip, origin: paris, destination: lyon, departs_at: at(7), arrives_at: at(12), price_cents: 3000) }
  let!(:cheap) { create(:trip, origin: paris, destination: lyon, departs_at: at(15), arrives_at: at(18), price_cents: 1900) }

  before { create(:trip, origin: lyon, destination: paris, departs_at: at(8), arrives_at: at(12)) }

  it "answers 400 when a search parameter is not a plain value" do
    get "/api/v1/trips/search", params: { origin: { code: "PARBER" }, destination: "LYSPD", date: date.iso8601 }
    expect(response).to have_http_status(:bad_request)
  end

  it "searches trips for a route and day, sorted by price" do
    get "/api/v1/trips/search", params: { origin: "PARBER", destination: "LYSPD", date: date.iso8601, sort: "price" }

    expect(response).to have_http_status(:ok)
    expect(json["data"].map { _1["id"] }).to eq([ cheap.id, early.id ])
    expect(json["data"].first).to include("available_seats" => 8, "duration_minutes" => 180)
  end

  it "hides trips without enough seats for the party" do
    get "/api/v1/trips/search", params: { origin: "PARBER", destination: "LYSPD", date: date.iso8601, passengers: 6 }
    expect(json["data"].size).to eq(2)

    Bookings::Create.call(user: create(:user), trip: cheap,
                          passengers: %w[1A 1B 1C].map { |s| { full_name: "P", seat_number: s } })
    get "/api/v1/trips/search", params: { origin: "PARBER", destination: "LYSPD", date: date.iso8601, passengers: 6 }
    expect(json["data"].map { _1["id"] }).to eq([ early.id ])
  end

  it "returns 400 for a malformed date" do
    get "/api/v1/trips/search", params: { origin: "PARBER", destination: "LYSPD", date: "tomorrow-ish" }
    expect(response).to have_http_status(:bad_request)
  end

  it "shows a seat map with booked and held seats" do
    booking = Bookings::Create.call(user: create(:user), trip: early, passengers: [ { full_name: "A", seat_number: "1A" } ])
    Bookings::Confirm.call(booking:, payment_token: "tok_visa")
    SeatHold.new(early.id).acquire!(%w[2D], owner: "someone")

    get "/api/v1/trips/#{early.id}"

    states = json["seat_map"].to_h { [ _1["seat"], _1["state"] ] }
    expect(states.values_at("1A", "2D", "1B")).to eq(%w[booked held available])
    expect(json["available_seats"]).to eq(6)
  end
end
