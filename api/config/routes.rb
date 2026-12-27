Rails.application.routes.draw do
  # Liveness: the app booted. Does not touch the database.
  get "up" => "rails/health#show", as: :rails_health_check

  # Readiness: the app can serve requests, database included.
  get "health" => "health#show"

  # The same path in development and production, where Rails also serves the web app.
  scope "/api" do
    get "ranking" => "rankings#show"
  end
end
