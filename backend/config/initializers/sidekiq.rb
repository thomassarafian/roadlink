Sidekiq.configure_server do |config|
  config.redis = { url: RedisPool.url }
end

Sidekiq.configure_client do |config|
  config.redis = { url: RedisPool.url }
end
