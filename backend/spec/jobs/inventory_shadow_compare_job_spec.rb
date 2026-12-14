require "rails_helper"

RSpec.describe InventoryShadowCompareJob do
  let(:trip) { create(:trip, :partner) }

  it "logs divergences between legacy and Common API inventories" do
    common_api = instance_double(Inventory::CommonApiProvider, unavailable_seats: %w[1C])
    allow(Rails.logger).to receive(:warn)

    described_class.perform_now(trip.id, common_api:)

    expect(Rails.logger).to have_received(:warn)
      .with(hash_including(event: "inventory_shadow_mismatch", only_common_api: %w[1C]))
  end
end
