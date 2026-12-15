# Demo data across several markets: FR, DE, ES, IT, PL.
STATIONS = [
  { code: "PARBER", name: "Paris Bercy", city: "Paris", country_code: "FR", time_zone: "Europe/Paris", latitude: 48.8355, longitude: 2.3828 },
  { code: "LYSPD", name: "Lyon Part-Dieu", city: "Lyon", country_code: "FR", time_zone: "Europe/Paris", latitude: 45.7606, longitude: 4.8590 },
  { code: "MRSST", name: "Marseille Saint-Charles", city: "Marseille", country_code: "FR", time_zone: "Europe/Paris", latitude: 43.3027, longitude: 5.3806 },
  { code: "BERZOB", name: "Berlin ZOB", city: "Berlin", country_code: "DE", time_zone: "Europe/Berlin", latitude: 52.5072, longitude: 13.2799 },
  { code: "MUCZOB", name: "München ZOB", city: "Munich", country_code: "DE", time_zone: "Europe/Berlin", latitude: 48.1425, longitude: 11.5497 },
  { code: "BCNNRD", name: "Barcelona Nord", city: "Barcelona", country_code: "ES", time_zone: "Europe/Madrid", latitude: 41.3948, longitude: 2.1834 },
  { code: "MADSC", name: "Madrid Sur", city: "Madrid", country_code: "ES", time_zone: "Europe/Madrid", latitude: 40.3943, longitude: -3.6786 },
  { code: "MILLAM", name: "Milano Lampugnano", city: "Milan", country_code: "IT", time_zone: "Europe/Rome", latitude: 45.4891, longitude: 9.1269 },
  { code: "WAWZAC", name: "Warszawa Zachodnia", city: "Warsaw", country_code: "PL", time_zone: "Europe/Warsaw", latitude: 52.2196, longitude: 20.9653 }
].freeze

ROUTES = [
  %w[PARBER LYSPD 270 2900 EUR], %w[LYSPD PARBER 270 2900 EUR], %w[LYSPD MRSST 200 1900 EUR],
  %w[PARBER BERZOB 840 5900 EUR], %w[BERZOB MUCZOB 420 3500 EUR], %w[MUCZOB MILLAM 450 3900 EUR],
  %w[BCNNRD MADSC 480 2500 EUR], %w[MADSC BCNNRD 480 2500 EUR], %w[BERZOB WAWZAC 540 14900 PLN],
  %w[PARBER BCNNRD 900 6900 EUR]
].freeze

ActiveRecord::Base.transaction do
  stations = STATIONS.to_h { |attrs| [ attrs[:code], Station.find_or_create_by!(code: attrs[:code]) { |s| s.assign_attributes(attrs) } ] }

  legacy = Operator.find_or_create_by!(code: "RLX") { |o| o.assign_attributes(name: "Roadlink Express", inventory_source: "legacy") }
  partner = Operator.find_or_create_by!(code: "EUL") { |o| o.assign_attributes(name: "EuroLiner Partner", inventory_source: "common_api") }

  FeatureFlag.find_or_create_by!(key: Inventory::Gateway::FLAG) do |f|
    f.assign_attributes(enabled: false, rollout_percentage: 0, allowed_markets: %w[DE],
                        description: "Serve partner inventory from the group Common API")
  end
  FeatureFlag.find_or_create_by!(key: Inventory::Gateway::SHADOW_FLAG) do |f|
    f.assign_attributes(enabled: true, rollout_percentage: 100, allowed_markets: [],
                        description: "Compare legacy and Common API availability in the background")
  end

  if Trip.none?
    (0..13).each do |day|
      ROUTES.each_with_index do |(from, to, minutes, cents, currency), index|
        [ 7, 13, 19 ].each_with_index do |hour, slot|
          origin = stations.fetch(from)
          departs = ActiveSupport::TimeZone[origin.time_zone].now.beginning_of_day + day.days + hour.hours + (index * 5).minutes
          operator = index.even? ? legacy : partner
          Trip.create!(
            operator:, origin:, destination: stations.fetch(to),
            departs_at: departs, arrives_at: departs + minutes.to_i.minutes,
            price_cents: cents.to_i + slot * 300, currency:,
            external_ref: operator.common_api? ? "J-#{from}-#{to}-#{day}-#{slot}" : nil,
            amenities: [ "wifi", "power_outlets", ("toilet" if minutes.to_i > 240) ].compact
          )
        end
      end
    end
  end

  # These accounts have a public password: never create them on a real deployment.
  if Rails.env.local? || ENV["SEED_DEMO_USERS"] == "true"
    User.find_or_create_by!(email: "demo@roadlink.dev") { |u| u.assign_attributes(full_name: "Demo Traveller", password: "password123") }
    User.find_or_create_by!(email: "admin@roadlink.dev") { |u| u.assign_attributes(full_name: "Ops Admin", password: "password123", role: "admin") }
  end
end

puts "Seeded #{Station.count} stations, #{Trip.count} trips, #{User.count} users"
