require "rails_helper"

RSpec.describe "Auth API" do
  it "signs up and returns a token" do
    post "/api/v1/auth/signup", params: { user: { email: "New@Example.com", password: "password123", full_name: "New" } }, as: :json

    expect(response).to have_http_status(:created)
    expect(json["user"]["email"]).to eq("new@example.com")
    expect(AuthToken.decode(json["token"])["sub"]).to eq(User.last.id)
  end

  it "rejects wrong credentials with a localized error" do
    create(:user, email: "a@example.com")
    post "/api/v1/auth/login", params: { email: "a@example.com", password: "nope" },
                               headers: { "Accept-Language" => "fr-FR,fr;q=0.9" }, as: :json

    expect(response).to have_http_status(:unauthorized)
    expect(json["error"]).to include("code" => "invalid_credentials", "message" => "Email ou mot de passe invalide")
  end

  it "protects /me" do
    get "/api/v1/me"
    expect(response).to have_http_status(:unauthorized)

    user = create(:user)
    get "/api/v1/me", headers: auth_headers(user)
    expect(json["id"]).to eq(user.id)
  end
end
