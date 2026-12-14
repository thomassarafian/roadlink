# Kubernetes probes.
#  /healthz : liveness  — the process answers (no dependency checks, to avoid restart storms)
#  /readyz  : readiness — PostgreSQL and Redis reachable, so the pod can take traffic
class HealthController < ActionController::API
  def live
    render json: { status: "ok" }
  end

  def ready
    checks = { database: check { ActiveRecord::Base.connection.select_value("SELECT 1") == 1 },
               redis: check { RedisPool.with { |r| r.ping == "PONG" } } }
    healthy = checks.values.all?
    render json: { status: healthy ? "ok" : "degraded", checks:, version: ENV.fetch("APP_VERSION", "dev") },
           status: healthy ? :ok : :service_unavailable
  end

  private

  def check
    yield
  rescue StandardError
    false
  end
end
