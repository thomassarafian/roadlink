module Payments
  # Stand-in for a PSP (Stripe, Adyen…). Token "tok_declined" simulates a refusal.
  class FakeGateway
    def charge(amount_cents:, currency:, token:, reference:)
      raise Declined, "card_declined" if token.blank? || token == "tok_declined"

      Rails.logger.info(event: "payment_charged", reference:, amount_cents:, currency:)
      "pay_#{SecureRandom.hex(8)}"
    end

    def refund(payment_ref)
      Rails.logger.info(event: "payment_refunded", payment_ref:)
      true
    end
  end
end
