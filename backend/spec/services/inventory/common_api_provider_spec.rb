require "rails_helper"

RSpec.describe Inventory::CommonApiProvider do
  let(:base_url) { "https://common-api.test" }
  let(:client) { Inventory::CommonApi::Client.new(base_url:, token: "secret") }
  let(:provider) { described_class.new(client:) }
  let(:trip) { create(:trip, :partner, external_ref: "J-PAR-BER-1", seat_rows: 4) }

  describe "#unavailable_seats" do
    it "maps Common API seat labels and states to our seat numbers" do
      stub_request(:get, "#{base_url}/v2/journeys/J-PAR-BER-1/availability")
        .with(headers: { "Authorization" => "Bearer secret" })
        .to_return_json(body: { seats: [ { label: "01A", state: "OCCUPIED" }, { label: "01B", state: "FREE" },
                                         { label: "02C", state: "BLOCKED" } ] })

      expect(provider.unavailable_seats(trip)).to match_array(%w[1A 2C])
    end

    it "raises UnavailableError on upstream failures and opens the circuit" do
      stub_request(:get, %r{/availability}).to_return(status: 503)

      5.times { expect { provider.unavailable_seats(trip) }.to raise_error(Inventory::UnavailableError) }
      expect { provider.unavailable_seats(trip) }.to raise_error(CircuitBreaker::OpenError)
    end
  end

  describe "#reserve" do
    let(:booking) { Bookings::Create.call(user: create(:user), trip:, passengers: [ { full_name: "Ana", seat_number: "3D" } ]) }

    before { allow_any_instance_of(described_class).to receive(:unavailable_seats).and_return([]) }

    it "sends an idempotent reservation in the Common API format" do
      request = stub_request(:post, "#{base_url}/v2/reservations")
        .with(headers: { "Idempotency-Key" => "roadlink-#{booking.reference}" },
              body: hash_including("journey_id" => "J-PAR-BER-1",
                                   "travellers" => [ { "name" => "Ana", "seat_label" => "03D" } ]))
        .to_return_json(status: 201, body: { reservation_id: "CR-998" })

      expect(provider.reserve(booking)).to eq("CR-998")
      expect(request).to have_been_requested
    end

    it "translates a 409 into SeatsTakenError with our seat numbers" do
      stub_request(:post, "#{base_url}/v2/reservations")
        .to_return_json(status: 409, body: { unavailable_seats: [ "03D" ] })

      expect { provider.reserve(booking) }.to raise_error(Inventory::SeatsTakenError) { |e| expect(e.seats).to eq(%w[3D]) }
    end
  end
end
