class HealthController < ApplicationController
  allow_anonymous

  def show
    ActiveRecord::Base.connection.select_value("SELECT 1")
    render json: { status: "ok", database: "ok" }
  rescue ActiveRecord::ActiveRecordError => error
    # Keep the details in the log: the endpoint is public.
    logger.error("Health check failed: #{error.class}: #{error.message}")
    render json: { status: "error", database: "unavailable" }, status: :service_unavailable
  end
end
