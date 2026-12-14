require "rails_helper"

RSpec.describe "Admin feature flags API" do
  let!(:flag) { create(:feature_flag, key: "common_api_inventory", enabled: false, rollout_percentage: 0) }

  it "is restricted to admins" do
    get "/api/v1/admin/feature_flags", headers: auth_headers(create(:user))
    expect(response).to have_http_status(:forbidden)
  end

  it "lets an admin roll out the Common API to a market" do
    patch "/api/v1/admin/feature_flags/common_api_inventory",
          params: { feature_flag: { enabled: true, rollout_percentage: 25, allowed_markets: %w[DE PL] } },
          headers: auth_headers(create(:user, :admin)), as: :json

    expect(response).to have_http_status(:ok)
    expect(flag.reload).to have_attributes(enabled: true, rollout_percentage: 25, allowed_markets: %w[DE PL])
  end
end
