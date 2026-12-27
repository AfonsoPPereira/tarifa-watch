class ApplicationController < ActionController::API
  include ActionController::Cookies
  include Authentication

  rescue_from ActiveRecord::RecordNotFound do
    head :not_found
  end

  private

  def render_errors(record)
    render json: { errors: record.errors }, status: :unprocessable_content
  end
end
