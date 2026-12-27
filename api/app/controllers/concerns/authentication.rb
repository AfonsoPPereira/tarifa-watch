# Every action needs a login unless its controller says otherwise.
module Authentication
  extend ActiveSupport::Concern

  COOKIE = :session_id

  included do
    before_action :require_login
  end

  class_methods do
    def allow_anonymous(**options)
      skip_before_action :require_login, **options
    end
  end

  private

  def require_login
    head :unauthorized unless current_user
  end

  def current_user = current_session&.user

  def current_session
    @current_session ||= Session.active.find_by(id: cookies.signed[COOKIE]) if cookies.signed[COOKIE]
  end

  # same_site: :strict keeps other sites from sending requests as the user, which
  # is why there are no CSRF tokens.
  def log_in(user)
    user.sessions.where(created_at: ...Session::LIFETIME.ago).delete_all
    @current_session = user.sessions.create!
    cookies.signed[COOKIE] = {
      value: @current_session.id, expires: Session::LIFETIME, httponly: true, same_site: :strict
    }
  end

  def log_out
    current_session&.destroy!
    @current_session = nil
    cookies.delete(COOKIE)
  end
end
