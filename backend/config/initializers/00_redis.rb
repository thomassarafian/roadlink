# Single connection pool shared by seat holds, the circuit breaker and Rack::Attack.
# Sidekiq manages its own pool (see config/initializers/sidekiq.rb).
module RedisPool
  def self.url
    ENV.fetch("REDIS_URL") { Rails.env.test? ? "redis://localhost:6379/15" : "redis://localhost:6379/0" }
  end

  def self.pool
    @pool ||= ConnectionPool.new(size: ENV.fetch("RAILS_MAX_THREADS", 5).to_i, timeout: 2) do
      Redis.new(url: url, connect_timeout: 1, read_timeout: 1, write_timeout: 1)
    end
  end

  def self.with(&) = pool.with(&)
end
