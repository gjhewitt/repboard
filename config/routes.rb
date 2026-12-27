Rails.application.routes.draw do
  root "home#index"

  get "/dashboard" => "dashboard#index", as: :dashboard
  get "/client-dashboard" => "client_dashboard#index", as: :client_dashboard

  # Routes for the Review resource:
  resources :reviews, only: [ :create, :destroy ] do
    resource :flag, only: [ :create, :destroy ]
  end

  # Profile page
  get "/profile/:slug" => "profiles#show", as: :profile

  # Settings
  get "/settings" => "settings#edit", as: :settings
  patch "/settings" => "settings#update"

  # Admin moderation. Admins are set from the console only.
  # Each decision on a flagged review is its own resource, like resource :flag.
  namespace :admin do
    resources :reviews, only: :index do
      resource :hiding, only: :create
      resource :restoration, only: :create
    end
  end

  devise_for :users, controllers: { registrations: "users/registrations", passwords: "users/passwords" }
end
