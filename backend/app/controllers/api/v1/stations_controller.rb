module Api
  module V1
    class StationsController < ApplicationController
      def index
        stations = Station.search(params[:q]).order(:city, :name).limit(20)
        expires_in 10.minutes, public: true
        render json: { data: stations.map { |s| StationSerializer.new(s).as_json } }
      end
    end
  end
end
