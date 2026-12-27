Rails.application.routes.draw do
  # Liveness: the app booted. Does not touch the database.
  get "up" => "rails/health#show", as: :rails_health_check

  # Readiness: the app can serve requests, database included.
  get "health" => "health#show"

  get "ranking" => "rankings#show"
end
