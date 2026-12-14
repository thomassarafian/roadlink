Rails.application.config.middleware.insert_before 0, Rack::Cors do
  allow do
    origins(*ENV.fetch("CORS_ORIGINS", "http://localhost:8081,http://localhost:19006").split(","))
    resource "/api/*", headers: :any, methods: %i[get post patch put delete options],
                       expose: %w[X-Request-Id]
  end
end
