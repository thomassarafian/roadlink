module Inventory
  class SeatsTakenError < Error
    attr_reader :seats

    def initialize(seats)
      @seats = seats
      super("Seats no longer available: #{seats.join(', ')}")
    end
  end
end
