require "rails_helper"

RSpec.describe "Stations API" do
  it "searches stations by query" do
    lyon = create(:station, name: "Part-Dieu", city: "Lyon")
    create(:station, name: "Gare du Nord", city: "Paris")

    get "/api/v1/stations", params: { q: "lyon" }

    expect(response).to have_http_status(:ok)
    expect(json["data"]).to eq([
      {
        "code" => lyon.code,
        "name" => "Part-Dieu",
        "city" => "Lyon",
        "country_code" => "FR",
        "time_zone" => "Europe/Paris"
      }
    ])
  end
end
