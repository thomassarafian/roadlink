require "sidekiq/web"

Rails.application.routes.draw do
  get "/healthz", to: "health#live"
  get "/readyz", to: "health#ready"

  namespace :api do
    namespace :v1 do
      post "auth/signup", to: "auth#signup"
      post "auth/login", to: "auth#login"
      post "auth/logout", to: "auth#logout"
      get "me", to: "me#show"

      resources :stations, only: :index
      resources :trips, only: :show do
        get :search, on: :collection
      end
      resources :bookings, only: %i[index show create] do
        member do
          post :confirm
          post :cancel
        end
      end

      namespace :admin do
        resources :feature_flags, only: %i[index update]
      end
    end
  end
end
