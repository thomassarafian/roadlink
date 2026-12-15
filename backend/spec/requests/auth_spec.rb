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

  it "hashes the password even when the account does not exist" do
    expect(BCrypt::Password).to receive(:create).at_least(:once).and_call_original
    post "/api/v1/auth/login", params: { email: "nobody@example.com", password: "password123" }, as: :json
    expect(response).to have_http_status(:unauthorized)
  end

  it "limits login attempts per account, whatever the IP" do
    create(:user, email: "a@example.com")
    11.times do |i|
      post "/api/v1/auth/login", params: { email: "A@example.com", password: "nope" }, env: { "REMOTE_ADDR" => "203.0.113.#{i}" }, as: :json
    end
    expect(response).to have_http_status(:too_many_requests)
    expect(json["error"]["code"]).to eq("rate_limited")
  end

  it "revokes existing tokens on logout" do
    headers = auth_headers(create(:user))
    post "/api/v1/auth/logout", headers: headers
    expect(response).to have_http_status(:no_content)

    get "/api/v1/me", headers: headers
    expect(response).to have_http_status(:unauthorized)
  end

  it "rejects a token without an expiry" do
    user = create(:user)
    token = JWT.encode({ sub: user.id, ver: 0 }, AuthToken.secret, AuthToken::ALGORITHM)
    get "/api/v1/me", headers: { "Authorization" => "Bearer #{token}" }
    expect(response).to have_http_status(:unauthorized)
  end

  it "ignores a role sent at signup" do
    post "/api/v1/auth/signup", params: { user: { email: "x@example.com", password: "password123", full_name: "X", role: "admin" } }, as: :json
    expect(User.last.role).to eq("customer")
  end

  it "answers 400 to malformed parameters" do
    post "/api/v1/auth/signup", params: { user: "x" }, as: :json
    expect(response).to have_http_status(:bad_request)
    post "/api/v1/auth/login", params: { email: "a@example.com", password: { a: 1 } }, as: :json
    expect(response).to have_http_status(:bad_request)
  end

  it "protects /me" do
    get "/api/v1/me"
    expect(response).to have_http_status(:unauthorized)

    user = create(:user)
    get "/api/v1/me", headers: auth_headers(user)
    expect(json["id"]).to eq(user.id)
  end
end
