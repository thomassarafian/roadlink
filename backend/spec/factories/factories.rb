FactoryBot.define do
  factory :user do
    sequence(:email) { |n| "traveller#{n}@example.com" }
    full_name { "Jane Traveller" }
    password { "password123" }

    trait(:admin) { role { "admin" } }
  end

  factory :station do
    sequence(:code) { |n| "ST#{n.to_s.rjust(3, '0')}" }
    name { "Central station" }
    city { "Paris" }
    country_code { "FR" }
    time_zone { "Europe/Paris" }
  end

  factory :operator do
    sequence(:code) { |n| "OP#{n}" }
    name { "Roadlink Express" }
    inventory_source { "legacy" }

    trait(:common_api) { inventory_source { "common_api" } }
  end

  factory :trip do
    operator
    origin factory: :station
    destination factory: :station
    departs_at { 3.days.from_now.change(hour: 9) }
    arrives_at { departs_at + 4.hours }
    price_cents { 2500 }
    currency { "EUR" }
    seat_rows { 2 }
    seats_per_row { 4 }

    trait :partner do
      operator factory: %i[operator common_api]
      sequence(:external_ref) { |n| "J-#{n}" }
    end
  end

  factory :booking do
    user
    trip
    status { "pending" }
    total_cents { trip.price_cents }
    currency { trip.currency }
    expires_at { 15.minutes.from_now }

    after(:build) do |booking|
      booking.passengers << build(:passenger, booking:, trip: booking.trip) if booking.passengers.empty?
    end
  end

  factory :passenger do
    booking
    trip { booking.trip }
    full_name { "Jane Traveller" }
    seat_number { "1A" }
  end

  factory :feature_flag do
    sequence(:key) { |n| "flag_#{n}" }
    enabled { true }
    rollout_percentage { 100 }
    allowed_markets { [] }
  end
end
