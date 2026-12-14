require "rails_helper"

RSpec.describe FeatureFlag do
  it "is off when the flag does not exist" do
    expect(described_class.enabled?("missing")).to be(false)
  end

  it "restricts the flag to allowed markets" do
    create(:feature_flag, key: "common_api", allowed_markets: %w[DE])
    expect(described_class.enabled?("common_api", actor: 1, market: "DE")).to be(true)
    expect(described_class.enabled?("common_api", actor: 1, market: "FR")).to be(false)
  end

  it "buckets actors deterministically for a percentage rollout" do
    create(:feature_flag, key: "rollout", rollout_percentage: 30)
    results = (1..1000).map { |id| described_class.enabled?("rollout", actor: id) }

    expect(results.count(true)).to be_within(60).of(300)
    expect((1..1000).map { |id| described_class.enabled?("rollout", actor: id) }).to eq(results)
  end

  it "refreshes the cache when the flag changes" do
    flag = create(:feature_flag, key: "toggle", enabled: false)
    expect(described_class.enabled?("toggle")).to be(false)

    flag.update!(enabled: true)
    expect(described_class.enabled?("toggle")).to be(true)
  end
end
