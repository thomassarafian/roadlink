module Bookings
  # Domain error carrying a stable, machine-readable code for API clients.
  class Error < StandardError
    attr_reader :code, :details, :status

    def initialize(code, status: :unprocessable_entity, details: {})
      @code = code
      @status = status
      @details = details
      super(I18n.t("errors.#{code}", default: code.to_s.humanize))
    end
  end
end
