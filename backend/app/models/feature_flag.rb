# Lightweight feature flags stored in PostgreSQL and cached in Redis.
# Used to roll out the group Common API progressively, market by market.
class FeatureFlag < ApplicationRecord
  CACHE_TTL = 30.seconds

  validates :key, presence: true, uniqueness: true, format: { with: /\A[a-z0-9_]+\z/ }
  validates :rollout_percentage, numericality: { in: 0..100, only_integer: true }

  after_commit :expire_cache

  # Deterministic bucketing: the same actor always gets the same answer for a
  # given flag, so a user never flips between providers mid-funnel.
  def self.enabled?(key, actor: nil, market: nil)
    flag = cached(key)
    return false unless flag&.fetch("enabled")

    markets = flag.fetch("allowed_markets")
    return false if markets.any? && !markets.include?(market.to_s.upcase)

    percentage = flag.fetch("rollout_percentage")
    return true if percentage >= 100
    return false if percentage <= 0 || actor.nil?

    Zlib.crc32("#{key}:#{actor}") % 100 < percentage
  end

  def self.cached(key)
    Rails.cache.fetch(cache_key_for(key), expires_in: CACHE_TTL) do
      find_by(key: key.to_s)&.slice("enabled", "allowed_markets", "rollout_percentage")
    end
  end

  def self.cache_key_for(key) = "feature_flags/#{key}"

  private

  def expire_cache
    Rails.cache.delete(self.class.cache_key_for(key))
  end
end
