require "rails_helper"

RSpec.describe "Health checks", type: :request do
  describe "GET /up" do
    it "confirms the app booted" do
      get "/up"

      expect(response).to have_http_status(:ok)
    end
  end

  describe "GET /health" do
    it "reports ok when the database answers" do
      get "/health"

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to eq("status" => "ok", "database" => "ok")
    end

    it "returns 503 without leaking details when the database is down" do
      allow(ActiveRecord::Base).to receive(:connection)
        .and_raise(ActiveRecord::ConnectionNotEstablished, "secret-host refused")

      get "/health"

      expect(response).to have_http_status(:service_unavailable)
      expect(response.parsed_body).to eq("status" => "error", "database" => "unavailable")
    end
  end
end
