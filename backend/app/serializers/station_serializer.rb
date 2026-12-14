class StationSerializer
  def initialize(station) = @station = station

  def as_json(*)
    @station.slice(:code, :name, :city, :country_code, :time_zone)
  end
end
