# Minimal Redis-backed circuit breaker shared by every pod, so that one
# failing upstream does not make all API workers pile up on timeouts.
class CircuitBreaker
  class OpenError < StandardError; end

  def initialize(name, threshold: 5, cool_off: 30.seconds)
    @name = name
    @threshold = threshold
    @cool_off = cool_off
  end

  def call
    raise OpenError, "#{@name} circuit is open" if open?

    result = yield
    reset!
    result
  rescue OpenError
    raise
  rescue StandardError
    record_failure!
    raise
  end

  def open?
    RedisPool.with { |redis| redis.exists?(open_key) }
  end

  def reset!
    RedisPool.with { |redis| redis.del(failures_key, open_key) }
  end

  private

  def record_failure!
    RedisPool.with do |redis|
      failures = redis.incr(failures_key)
      redis.expire(failures_key, @cool_off.to_i)
      if failures >= @threshold
        redis.set(open_key, "1", ex: @cool_off.to_i)
        Rails.logger.warn(event: "circuit_open", circuit: @name, failures: failures)
      end
    end
  end

  def failures_key = "circuit:#{@name}:failures"
  def open_key = "circuit:#{@name}:open"
end
