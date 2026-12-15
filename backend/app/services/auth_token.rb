# JWT access tokens for the mobile app and the website. `ver` must match
# users.token_version, which lets us revoke them before they expire.
module AuthToken
  ALGORITHM = "HS256".freeze
  TTL = 7.days

  class Invalid < StandardError; end

  module_function

  def issue(user, ttl: TTL)
    payload = { sub: user.id, ver: user.token_version, exp: ttl.from_now.to_i, iat: Time.current.to_i }
    JWT.encode(payload, secret, ALGORITHM)
  end

  def decode(token)
    JWT.decode(token, secret, true, algorithm: ALGORITHM, required_claims: %w[sub exp]).first
  rescue JWT::DecodeError => e
    raise Invalid, e.message
  end

  def secret
    ENV["JWT_SECRET"].presence || Rails.application.secret_key_base
  end
end
