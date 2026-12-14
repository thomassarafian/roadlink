require "rails_helper"

RSpec.describe "Health probes" do
  it "reports liveness without touching dependencies" do
    get "/healthz"
    expect(response).to have_http_status(:ok)
  end

  it "reports readiness with dependency checks" do
    get "/readyz"
    expect(JSON.parse(response.body)["checks"]).to eq("database" => true, "redis" => true)
  end

  it "fails readiness when Redis is down" do
    allow(RedisPool).to receive(:with).and_raise(Redis::CannotConnectError)
    get "/readyz"
    expect(response).to have_http_status(:service_unavailable)
  end
end
