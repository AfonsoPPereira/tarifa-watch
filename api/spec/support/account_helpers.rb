module AccountHelpers
  PASSWORD = "correct horse battery"

  def create_user(email = "ana@example.com") = User.create!(email:, password: PASSWORD)

  def log_in_as(user)
    post "/api/session", params: { email: user.email, password: PASSWORD }, as: :json
  end
end

RSpec.configure { |config| config.include AccountHelpers, type: :request }
