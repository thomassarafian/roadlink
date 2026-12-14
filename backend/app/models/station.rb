class Station < ApplicationRecord
  has_many :departures, class_name: "Trip", foreign_key: :origin_id, inverse_of: :origin, dependent: :restrict_with_error
  has_many :arrivals, class_name: "Trip", foreign_key: :destination_id, inverse_of: :destination, dependent: :restrict_with_error

  validates :code, presence: true, uniqueness: true, format: { with: /\A[A-Z0-9]{3,8}\z/ }
  validates :name, :city, :time_zone, presence: true
  validates :country_code, presence: true, length: { is: 2 }

  scope :search, ->(query) {
    next all if query.blank?

    term = "%#{sanitize_sql_like(query.to_s.strip)}%"
    where("name ILIKE :term OR city ILIKE :term OR code ILIKE :term", term:)
  }
end
