require "rails_helper"

RSpec.describe Inventory::Gateway do
  let(:berlin) { create(:station, country_code: "DE", time_zone: "Europe/Berlin") }
  let(:trip) { create(:trip, :partner, origin: berlin) }
  let(:user) { create(:user) }

  it "uses the legacy provider for legacy operators" do
    legacy_trip = create(:trip)
    expect(described_class.for(legacy_trip, user:).provider.name).to eq("legacy")
  end

  it "keeps partner trips on legacy while the migration flag is off" do
    create(:feature_flag, key: described_class::FLAG, enabled: false)
    expect(described_class.for(trip, user:).provider.name).to eq("legacy")
  end

  it "routes partner trips to the Common API when the flag is on for the market" do
    create(:feature_flag, key: described_class::FLAG, allowed_markets: %w[DE])
    expect(described_class.for(trip, user:).provider.name).to eq("common_api")
  end

  it "falls back to legacy reads when the Common API is unavailable" do
    create(:feature_flag, key: described_class::FLAG)
    create(:booking, trip:, passengers: [ build(:passenger, trip:, seat_number: "2B", booking: nil) ])
    failing = instance_double(Inventory::CommonApiProvider, name: "common_api")
    allow(failing).to receive(:unavailable_seats).and_raise(Inventory::UnavailableError, "timeout")

    gateway = described_class.new(trip, user:, common_api: failing)
    expect(gateway.unavailable_seats).to eq(%w[2B])
  end

  it "never falls back for writes" do
    create(:feature_flag, key: described_class::FLAG)
    failing = instance_double(Inventory::CommonApiProvider, name: "common_api")
    allow(failing).to receive(:reserve).and_raise(Inventory::UnavailableError)

    expect { described_class.new(trip, user:, common_api: failing).reserve(build(:booking, trip:)) }
      .to raise_error(Inventory::UnavailableError)
  end

  it "schedules a shadow comparison while legacy is primary" do
    create(:feature_flag, key: described_class::SHADOW_FLAG)
    expect { described_class.for(trip, user:).unavailable_seats }
      .to have_enqueued_job(InventoryShadowCompareJob).with(trip.id)
  end
end
