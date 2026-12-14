# Rate limiting backed by Redis so limits are shared by every pod.
class Rack::Attack
  Rack::Attack.cache.store = ActiveSupport::Cache::RedisCacheStore.new(url: RedisPool.url, namespace: "rack_attack")

  throttle("auth/ip", limit: 10, period: 1.minute) do |req|
    req.ip if req.path.start_with?("/api/v1/auth") && req.post?
  end

  throttle("search/ip", limit: 120, period: 1.minute) do |req|
    req.ip if req.path == "/api/v1/trips/search"
  end

  self.throttled_responder = lambda do |_request|
    body = { error: { code: "rate_limited", message: "Too many requests" } }.to_json
    [ 429, { "Content-Type" => "application/json", "Retry-After" => "60" }, [ body ] ]
  end
end
