class SessionsController < ApplicationController
  allow_anonymous
  rate_limit to: 10, within: 3.minutes, only: :create

  def show
    render json: { email: current_user&.email }
  end

  def create
    # Takes the same time whether or not the email exists.
    user = User.authenticate_by(email: params[:email].to_s, password: params[:password].to_s)
    return head :unauthorized unless user

    log_in(user)
    render json: { email: user.email }
  end

  def destroy
    log_out
    head :no_content
  end
end
