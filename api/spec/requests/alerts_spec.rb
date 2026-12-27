require "rails_helper"

RSpec.describe "Alerts", type: :request do
  let(:user) { create_user }
  let(:home) { create_home_for(user) }

  def create_home_for(owner) = owner.homes.create!(contracted_power_kva: "6.9", tariff_type: "flat", yearly_kwh: "2000")

  def create_alert(home, sent_at:)
    supplier = Supplier.find_or_create_by!(code: "ACME", name: "Acme")
    offer = supplier.offers.find_or_create_by!(external_code: "ACME_01", name: "Luz", indexed: false, new_customer_discount: false)
    home.alerts.create!(offer:, yearly_saving: "120.5", sent_at:)
  end

  def save_rule(attributes) = put("/api/homes/#{home.id}/alert_rule", params: attributes, as: :json)

  def saved_rule
    get "/api/homes"
    response.parsed_body.sole["alert_rule"]
  end

  it "needs a login" do
    save_rule(min_yearly_saving: "50")
    expect(response).to have_http_status(:unauthorized)
    get "/api/homes/#{home.id}/alerts"
    expect(response).to have_http_status(:unauthorized)
  end

  it "hides somebody else's home" do
    other = create_home_for(create_user("rui@example.com"))
    log_in_as(user)

    put "/api/homes/#{other.id}/alert_rule", params: { min_yearly_saving: "50" }, as: :json
    expect(response).to have_http_status(:not_found)
    get "/api/homes/#{other.id}/alerts"
    expect(response).to have_http_status(:not_found)
    expect(AlertRule.count).to eq(0)
  end

  it "creates, changes and pauses the rule of a home" do
    home
    log_in_as(user)
    expect(saved_rule).to be_nil

    save_rule(min_yearly_saving: "50")
    expect(response).to have_http_status(:no_content)
    expect(saved_rule).to eq("min_yearly_saving" => "50.0", "active" => true)

    save_rule(min_yearly_saving: "80", active: false)
    expect(saved_rule).to eq("min_yearly_saving" => "80.0", "active" => false)
    expect(AlertRule.count).to eq(1)
  end

  it "rejects amounts that make no sense and keeps the saved rule" do
    log_in_as(user)
    save_rule(min_yearly_saving: "50")

    [ "0", "-5", "abc", "", "5001" ].each do |min_yearly_saving|
      save_rule(min_yearly_saving:)
      expect(response).to have_http_status(:unprocessable_content), min_yearly_saving
      expect(response.parsed_body["errors"].keys).to eq([ "min_yearly_saving" ])
    end
    expect(home.reload.alert_rule.min_yearly_saving).to eq(50)
  end

  it "lists the alerts sent, newest first" do
    create_alert(home, sent_at: Time.utc(2026, 12, 1, 9))
    create_alert(home, sent_at: Time.utc(2026, 12, 20, 9))
    log_in_as(user)
    get "/api/homes/#{home.id}/alerts"

    expect(response.parsed_body.map { |alert| alert["sent_at"][0, 10] }).to eq(%w[2026-12-20 2026-12-01])
    expect(response.parsed_body.first).to include(
      "yearly_saving" => "120.5", "offer" => { "code" => "ACME_01", "name" => "Luz", "supplier" => "Acme" }
    )
  end
end
