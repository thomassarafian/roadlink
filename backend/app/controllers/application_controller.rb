class ApplicationController < ActionController::API
  before_action :set_locale

  rescue_from ActiveRecord::RecordNotFound do
    render_error(:not_found, status: :not_found)
  end
  rescue_from ActionController::ParameterMissing do |e|
    render_error(:parameter_missing, status: :bad_request, details: { param: e.param })
  end
  rescue_from Bookings::Error do |e|
    render_error(e.code, status: e.status, details: e.details)
  end

  private

  attr_reader :current_user

  def authenticate!
    token = request.authorization.to_s.delete_prefix("Bearer ").presence
    payload = AuthToken.decode(token.to_s)
    user = User.find(payload.fetch("sub"))
    raise AuthToken::Invalid, "revoked" unless payload["ver"] == user.token_version

    @current_user = user
  rescue AuthToken::Invalid, ActiveRecord::RecordNotFound
    render_error(:unauthorized, status: :unauthorized)
  end

  def require_admin!
    render_error(:forbidden, status: :forbidden) unless current_user&.admin?
  end

  def render_rate_limited
    render_error(:rate_limited, status: :too_many_requests)
  end

  # Every error shares one envelope so the web and mobile clients handle them uniformly.
  def render_error(code, status:, details: {})
    render json: {
      error: { code:, message: I18n.t("errors.#{code}", default: code.to_s.humanize), details:, request_id: request.request_id }
    }, status:
  end

  def set_locale
    requested = request.headers["Accept-Language"].to_s.scan(/[a-z]{2}/).find { |l| I18n.available_locales.include?(l.to_sym) }
    I18n.locale = requested || I18n.default_locale
  end
end
