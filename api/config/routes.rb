Rails.application.routes.draw do
  # Liveness: the app booted. Does not touch the database.
  get "up" => "rails/health#show", as: :rails_health_check

  # Readiness: the app can serve requests, database included.
  get "health" => "health#show"

  # The same path in development and production, where Rails also serves the web app.
  scope "/api" do
    get "ranking" => "rankings#show"
    get "offers" => "offers#index"

    resource :user, only: :create
    resource :session, only: [ :show, :create, :destroy ]
    resources :homes, only: [ :index, :create, :update ] do
      resource :contract, only: [ :update, :destroy ]
      resource :alert_rule, only: :update
      resources :alerts, only: :index
      get "ranking" => "rankings#show"
    end
  end
end
