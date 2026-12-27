require "rails_helper"

RSpec.describe "Accounts", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  def sign_up(email: "ana@example.com", password: AccountHelpers::PASSWORD)
    post "/api/user", params: { email:, password: }, as: :json
  end

  def current_email
    get "/api/session"
    response.parsed_body["email"]
  end

  describe "signing up" do
    it "creates the account and logs in" do
      sign_up(email: " Ana@Example.com ")

      expect(response).to have_http_status(:created)
      expect(current_email).to eq("ana@example.com")
    end

    it "hides the session from scripts and from other sites" do
      sign_up

      expect(response.headers["set-cookie"]).to match(/httponly/i).and match(/samesite=strict/i)
    end

    {
      "an email already in use" => [ { email: "ANA@example.com" }, "email" ],
      "an invalid email" => [ { email: "ana" }, "email" ],
      "a short password" => [ { password: "short" }, "password" ],
      "a missing password" => [ { password: nil }, "password" ]
    }.each do |description, (input, field)|
      it "rejects #{description}" do
        create_user if description.include?("in use")
        sign_up(**input)

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.parsed_body["errors"].keys).to eq([ field ])
        expect(current_email).to be_nil
      end
    end
  end

  describe "logging in" do
    let!(:user) { create_user }

    it "accepts the right password only" do
      post "/api/session", params: { email: user.email, password: "wrong password" }, as: :json
      expect(response).to have_http_status(:unauthorized)
      expect(current_email).to be_nil

      log_in_as(user)
      expect(current_email).to eq(user.email)
    end

    it "answers the same for an unknown email" do
      post "/api/session", params: { email: "x@example.com", password: "wrong password" }, as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(response.body).to be_empty
    end

    it "rejects values that are not text" do
      post "/api/session", params: { email: { a: 1 }, password: [ 1 ] }, as: :json

      expect(response).to have_http_status(:unauthorized)
    end

    it "stops after ten attempts" do
      10.times { post "/api/session", params: { email: user.email, password: "wrong" }, as: :json }
      log_in_as(user)

      expect(response).to have_http_status(:too_many_requests)
    end

    it "ends the session on the server when logging out" do
      log_in_as(user)
      stolen = cookies["session_id"]
      delete "/api/session"
      cookies["session_id"] = stolen

      expect(current_email).to be_nil
    end

    it "expires after 30 days" do
      log_in_as(user)
      cookie = cookies["session_id"]
      travel 31.days
      cookies["session_id"] = cookie

      expect(current_email).to be_nil
    end

    it "ignores a forged cookie" do
      cookies["session_id"] = user.sessions.create!.id.to_s

      expect(current_email).to be_nil
    end
  end
end
