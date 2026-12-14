class Trip < ApplicationRecord
  STATUSES = %w[scheduled cancelled departed].freeze
  SEAT_LETTERS = %w[A B C D E F].freeze

  belongs_to :operator
  belongs_to :origin, class_name: "Station"
  belongs_to :destination, class_name: "Station"
  has_many :passengers, dependent: :restrict_with_error
  has_many :bookings, dependent: :restrict_with_error

  validates :departs_at, :arrives_at, presence: true
  validates :price_cents, numericality: { greater_than_or_equal_to: 0, only_integer: true }
  validates :currency, presence: true, length: { is: 3 }
  validates :status, inclusion: { in: STATUSES }
  validates :seats_per_row, numericality: { in: 1..SEAT_LETTERS.size }
  validates :seat_rows, numericality: { in: 1..30 }
  validate :arrival_after_departure
  validate :distinct_stations

  after_commit { Search::TripSearch.bump_catalog_version! }

  scope :bookable, -> { where(status: "scheduled").where("departs_at > ?", Time.current) }

  def seat_numbers
    @seat_numbers ||= (1..seat_rows).flat_map do |row|
      SEAT_LETTERS.first(seats_per_row).map { |letter| "#{row}#{letter}" }
    end
  end

  def capacity = seat_rows * seats_per_row

  def booked_seat_numbers
    passengers.where(active: true).pluck(:seat_number)
  end

  def duration_minutes
    ((arrives_at - departs_at) / 60).round
  end

  def bookable?
    status == "scheduled" && departs_at.future?
  end

  private

  def arrival_after_departure
    return if departs_at.blank? || arrives_at.blank?

    errors.add(:arrives_at, :after_departure) if arrives_at <= departs_at
  end

  def distinct_stations
    errors.add(:destination, :same_as_origin) if origin_id.present? && origin_id == destination_id
  end
end
