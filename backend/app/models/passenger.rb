class Passenger < ApplicationRecord
  belongs_to :booking
  belongs_to :trip

  validates :full_name, presence: true, length: { maximum: 120 }
  validates :seat_number, presence: true
  validate :seat_exists_on_trip

  private

  def seat_exists_on_trip
    return if trip.nil? || seat_number.blank?

    errors.add(:seat_number, :invalid) unless trip.seat_numbers.include?(seat_number)
  end
end
