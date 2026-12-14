class Booking < ApplicationRecord
  STATUSES = %w[pending confirmed cancelled expired].freeze
  HOLD_DURATION = 15.minutes
  FREE_CANCELLATION_WINDOW = 24.hours

  belongs_to :user
  belongs_to :trip
  has_many :passengers, dependent: :destroy

  validates :reference, presence: true, uniqueness: true
  validates :status, inclusion: { in: STATUSES }
  validates :total_cents, numericality: { greater_than_or_equal_to: 0 }
  validates :currency, presence: true

  before_validation :assign_reference, on: :create

  scope :expirable, -> { where(status: "pending").where("expires_at <= ?", Time.current) }
  scope :recent_first, -> { order(created_at: :desc) }

  STATUSES.each do |value|
    define_method(:"#{value}?") { status == value }
  end

  def refundable?
    confirmed? && trip.departs_at - Time.current >= FREE_CANCELLATION_WINDOW
  end

  def release_seats!
    passengers.update_all(active: false, updated_at: Time.current)
  end

  private

  def assign_reference
    self.reference ||= loop do
      candidate = "RL-#{SecureRandom.alphanumeric(6).upcase}"
      break candidate unless Booking.exists?(reference: candidate)
    end
  end
end
