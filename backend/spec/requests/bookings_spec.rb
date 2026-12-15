require "rails_helper"

RSpec.describe "Bookings API" do
  let(:user) { create(:user) }
  let(:trip) { create(:trip) }
  let(:headers) { auth_headers(user).merge("Idempotency-Key" => "mobile-retry-1") }
  let(:payload) { { trip_id: trip.id, passengers: [ { full_name: "Ana", seat_number: "1A" } ] } }

  it "runs the full booking funnel: create, confirm, list, cancel" do
    post "/api/v1/bookings", params: payload, headers:, as: :json
    expect(response).to have_http_status(:created)
    reference = json["reference"]

    post "/api/v1/bookings/#{reference}/confirm", params: { payment_token: "tok_visa" }, headers:, as: :json
    expect(json["status"]).to eq("confirmed")

    get "/api/v1/bookings", headers: auth_headers(user)
    expect(json["data"].map { _1["reference"] }).to eq([ reference ])

    post "/api/v1/bookings/#{reference}/cancel", headers: auth_headers(user)
    expect(json["status"]).to eq("cancelled")
  end

  it "does not create duplicates when the client retries" do
    2.times { post "/api/v1/bookings", params: payload, headers:, as: :json }
    expect(Booking.count).to eq(1)
  end

  it "returns 409 with the conflicting seats" do
    Bookings::Create.call(user: create(:user), trip:, passengers: [ { full_name: "X", seat_number: "1A" } ])
    post "/api/v1/bookings", params: payload, headers:, as: :json

    expect(response).to have_http_status(:conflict)
    expect(json["error"]).to include("code" => "seats_unavailable", "details" => { "seats" => [ "1A" ] })
  end

  it "returns 402 when the payment is declined" do
    booking = Bookings::Create.call(user:, trip:, passengers: [ { full_name: "A", seat_number: "1B" } ])
    post "/api/v1/bookings/#{booking.reference}/confirm", params: { payment_token: "tok_declined" }, headers:, as: :json
    expect(response).to have_http_status(:payment_required)
  end

  it "limits how fast one user can hold seats" do
    11.times { post "/api/v1/bookings", params: payload, headers:, as: :json }
    expect(response).to have_http_status(:too_many_requests)
  end

  it "answers 400 to malformed passengers" do
    post "/api/v1/bookings", params: { trip_id: trip.id, passengers: [ "x" ] }, headers:, as: :json
    expect(response).to have_http_status(:bad_request)
  end

  it "does not expose other users' bookings" do
    other = Bookings::Create.call(user: create(:user), trip:, passengers: [ { full_name: "A", seat_number: "2A" } ])
    get "/api/v1/bookings/#{other.reference}", headers: auth_headers(user)
    expect(response).to have_http_status(:not_found)
  end
end
