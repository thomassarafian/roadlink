module Inventory
  module CommonApi
    # Anti-corruption layer: translates the group API vocabulary into ours so
    # that controllers, serializers and the mobile app stay unaware of it.
    #
    #   Common API seat label  "01A"   <-> Roadlink seat "1A"
    #   Common API state       "OCCUPIED" / "BLOCKED" / "FREE"
    module Mapper
      UNAVAILABLE_STATES = %w[OCCUPIED BLOCKED].freeze

      module_function

      def seat_from_label(label)
        label.to_s.sub(/\A0+/, "")
      end

      def label_from_seat(seat)
        row, letter = seat.match(/\A(\d+)([A-Z])\z/).captures
        format("%02d%s", row.to_i, letter)
      end

      def unavailable_seats(payload)
        Array(payload["seats"])
          .select { |seat| UNAVAILABLE_STATES.include?(seat["state"]) }
          .map { |seat| seat_from_label(seat["label"]) }
      end

      def reservation_payload(booking)
        {
          journey_id: booking.trip.external_ref,
          partner_reference: booking.reference,
          currency: booking.currency,
          amount: { value: booking.total_cents, exponent: 2 },
          travellers: booking.passengers.map do |passenger|
            { name: passenger.full_name, seat_label: label_from_seat(passenger.seat_number) }
          end
        }
      end
    end
  end
end
