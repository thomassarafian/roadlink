require "rails_helper"

RSpec.describe Bookings::Confirm do
  let(:booking) { Bookings::Create.call(user: create(:user), trip:, passengers: [ { full_name: "Ana", seat_number: "1A" } ]) }
  let(:trip) { create(:trip) }

  it "charges and confirms the booking, then releases the Redis hold" do
    result = described_class.call(booking:, payment_token: "tok_visa")

    expect(result).to be_confirmed
    expect(result.payment_ref).to start_with("pay_")
    expect(result.inventory_provider).to eq("legacy")
    expect(SeatHold.new(trip.id).held_seats(%w[1A])).to be_empty
    expect(BookingConfirmedJob).to have_been_enqueued.with(booking.id)
  end

  it "is idempotent once confirmed" do
    described_class.call(booking:, payment_token: "tok_visa")
    expect { described_class.call(booking:, payment_token: "tok_visa") }.not_to raise_error
  end

  it "keeps the booking pending when the payment is declined" do
    expect { described_class.call(booking:, payment_token: "tok_declined") }
      .to raise_error(Bookings::Error) { |e| expect(e.status).to eq(:payment_required) }
    expect(booking.reload).to be_pending
  end

  it "refuses an expired hold" do
    booking.update!(expires_at: 1.minute.ago)
    expect { described_class.call(booking:, payment_token: "tok_visa") }
      .to raise_error(Bookings::Error) { |e| expect(e.code).to eq(:booking_expired) }
  end

  it "refunds the customer when the inventory owner rejects the reservation" do
    payments = instance_double(Payments::FakeGateway, charge: "pay_123", refund: true)
    allow_any_instance_of(Inventory::LegacyProvider).to receive(:reserve).and_raise(Inventory::UnavailableError)

    expect { described_class.call(booking:, payment_token: "tok_visa", payments:) }
      .to raise_error(Bookings::Error) { |e| expect(e.code).to eq(:inventory_unavailable) }
    expect(payments).to have_received(:refund).with("pay_123")
    expect(booking.reload).to be_pending
  end
end
