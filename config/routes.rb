require "sidekiq/web"

Rails.application.routes.draw do
  mount Sidekiq::Web => "/sidekiq" if Rails.env.development?

  get "up" => "rails/health#show", as: :rails_health_check

  resources :return_requests, only: [ :index, :show, :new, :create ]

  get "/integrations/vehicle_models", to: "integrations#vehicle_models"
  get "/integrations/discontinued_models", to: "integrations#discontinued_models"

  resources :rules, only: [ :index ]

  root "return_requests#index"
end
