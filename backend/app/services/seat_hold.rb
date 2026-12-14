# Short-lived seat reservations kept in Redis while the customer pays.
#
# PostgreSQL stays the source of truth (a partial unique index forbids two
# active passengers on the same seat). Redis holds give us a fast, contention-free
# first line of defence and let the seat map show "held" seats in real time.
class SeatHold
  class Conflict < StandardError
    attr_reader :seats

    def initialize(seats)
      @seats = seats
      super("Seats already held: #{seats.join(', ')}")
    end
  end

  def initialize(trip_id)
    @trip_id = trip_id
  end

  # Atomically holds every seat or none (Lua script runs as a single Redis op).
  ACQUIRE_SCRIPT = <<~LUA
    for i, key in ipairs(KEYS) do
      local current = redis.call("GET", key)
      if current and current ~= ARGV[1] then
        return i
      end
    end
    for _, key in ipairs(KEYS) do
      redis.call("SET", key, ARGV[1], "PX", ARGV[2])
    end
    return 0
  LUA

  RELEASE_SCRIPT = <<~LUA
    local released = 0
    for _, key in ipairs(KEYS) do
      if redis.call("GET", key) == ARGV[1] then
        redis.call("DEL", key)
        released = released + 1
      end
    end
    return released
  LUA

  def acquire!(seats, owner:, ttl: Booking::HOLD_DURATION)
    keys = seats.map { |seat| key_for(seat) }
    result = RedisPool.with do |redis|
      redis.eval(ACQUIRE_SCRIPT, keys: keys, argv: [ owner.to_s, (ttl.to_f * 1000).to_i ])
    end
    raise Conflict.new([ seats[result - 1] ]) unless result.zero?

    true
  end

  def release(seats, owner:)
    return 0 if seats.empty?

    RedisPool.with do |redis|
      redis.eval(RELEASE_SCRIPT, keys: seats.map { |seat| key_for(seat) }, argv: [ owner.to_s ])
    end
  end

  def held_seats(candidates)
    return [] if candidates.empty?

    values = RedisPool.with { |redis| redis.mget(*candidates.map { |seat| key_for(seat) }) }
    candidates.zip(values).filter_map { |seat, value| seat if value }
  end

  private

  def key_for(seat) = "seat_hold:trip:#{@trip_id}:#{seat}"
end
