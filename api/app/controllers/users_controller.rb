class UsersController < ApplicationController
  allow_anonymous
  rate_limit to: 10, within: 10.minutes

  def create
    user = User.new(params.permit(:email, :password))
    return render_errors(user) unless user.save

    log_in(user)
    render json: { email: user.email }, status: :created
  rescue ActiveRecord::RecordNotUnique
    # Two sign-ups at once. Validating again reports the email as taken.
    user.validate
    render_errors(user)
  end
end
