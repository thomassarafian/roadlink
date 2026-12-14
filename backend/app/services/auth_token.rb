# Stateless JWT access tokens for the mobile app and the website.
module AuthToken
  ALGORITHM = "HS256".freeze
  TTL = 7.days

  class Invalid < StandardError; end

  module_function

  def issue(user, ttl: TTL)
    payload = { sub: user.id, role: user.role, exp: ttl.from_now.to_i, iat: Time.current.to_i }
    JWT.encode(payload, secret, ALGORITHM)
  end

  def decode(token)
    JWT.decode(token, secret, true, algorithm: ALGORITHM).first
  rescue JWT::DecodeError => e
    raise Invalid, e.message
  end

  def secret
    ENV.fetch("JWT_SECRET") { Rails.application.secret_key_base }
  end
end
