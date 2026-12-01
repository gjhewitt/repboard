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
  namespace :admin do
    resources :reviews, only: :index
  end

  devise_for :users
end
