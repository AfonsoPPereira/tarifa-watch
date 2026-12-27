require "rails_helper"

RSpec.describe "Homes", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create_user }
  let(:flat_home) { { contracted_power_kva: "6.9", tariff_type: "flat", yearly_kwh: "2000" } }
  let(:typed_contract) { { power_per_day: "0.4", flat_per_kwh: "0.2" } }

  let(:offer) do
    supplier = Supplier.create!(code: "ACME", name: "Acme")
    supplier.offers.create!(
      external_code: "ACME_01", name: "Luz", indexed: false, new_customer_discount: false, discount_per_year: 30
    ).tap do |offer|
      offer.prices.create!(
        contracted_power_kva: "6.9", tariff_type: :flat, power_per_day: "0.3", flat_per_kwh: "0.15", valid_from: Date.new(2026, 12, 1)
      )
    end
  end

  def body = response.parsed_body

  def create_home(attributes = flat_home)
    post "/api/homes", params: attributes, as: :json
    body["id"]
  end

  def saved_home
    get "/api/homes"
    body.sole
  end

  describe "without a login" do
    it "refuses every action on homes" do
      home = user.homes.create!(flat_home)

      [
        [ :get, "/api/homes" ], [ :post, "/api/homes" ], [ :patch, "/api/homes/#{home.id}" ],
        [ :get, "/api/homes/#{home.id}/ranking" ], [ :put, "/api/homes/#{home.id}/contract" ],
        [ :delete, "/api/homes/#{home.id}/contract" ]
      ].each do |verb, path|
        public_send(verb, path)
        expect(response).to have_http_status(:unauthorized), "#{verb} #{path}"
      end
    end
  end

  describe "with somebody else's home" do
    it "neither shows it nor changes it" do
      other = create_user("rui@example.com").homes.create!(flat_home)
      Contract.create!(home: other, **typed_contract)
      log_in_as(user)

      get "/api/homes"
      expect(body).to eq([])
      [
        [ :patch, "", flat_home.merge(yearly_kwh: "1") ], [ :get, "/ranking", {} ],
        [ :put, "/contract", typed_contract ], [ :delete, "/contract", {} ]
      ].each do |verb, path, params|
        public_send(verb, "/api/homes/#{other.id}#{path}", params:, as: :json)
        expect(response).to have_http_status(:not_found), "#{verb} #{path}"
      end
      expect(other.reload).to have_attributes(yearly_kwh: 2000, contract: be_present)
    end

    it "cannot give a home to another user" do
      other = create_user("rui@example.com")
      log_in_as(user)
      create_home(flat_home.merge(user_id: other.id))

      expect(Home.sole.user).to eq(user)
    end
  end

  describe "when logged in" do
    before do
      travel_to Time.zone.local(2026, 12, 27, 12)
      Rails.application.load_seed
      ImportRun.create!(status: :succeeded, started_at: Time.current, finished_at: Time.current)
      log_in_as(user)
    end

    it "saves a home and updates it" do
      id = create_home
      expect(response).to have_http_status(:created)

      patch "/api/homes/#{id}", params: { tariff_type: "two_period", yearly_kwh_peak: 1200, yearly_kwh_off_peak: 800 }, as: :json
      expect(saved_home).to include(
        "id" => id, "contracted_power_kva" => "6.9", "tariff_type" => "two_period",
        "yearly_kwh" => nil, "yearly_kwh_peak" => "1200.0", "yearly_kwh_off_peak" => "800.0", "contract" => nil
      )
    end

    it "rejects invalid values" do
      create_home(flat_home.merge(contracted_power_kva: "7", yearly_kwh: "abc"))

      expect(response).to have_http_status(:unprocessable_content)
      expect(body["errors"].keys).to eq(%w[contracted_power_kva yearly_kwh])
      expect(Home.count).to eq(0)
    end

    it "stores a typed contract and replaces it" do
      id = create_home
      put "/api/homes/#{id}/contract", params: typed_contract, as: :json
      put "/api/homes/#{id}/contract", params: typed_contract.merge(flat_per_kwh: "0.25"), as: :json

      expect(response).to have_http_status(:no_content)
      expect(saved_home["contract"]).to include("power_per_day" => "0.4", "flat_per_kwh" => "0.25", "offer" => nil)
    end

    it "keeps the price of a picked offer when the offer changes" do
      id = create_home
      put "/api/homes/#{id}/contract", params: { offer_code: offer.external_code }, as: :json
      offer.prices.update_all(flat_per_kwh: "0.5")
      offer.update!(discount_per_year: 0)

      expect(saved_home["contract"]).to include(
        "flat_per_kwh" => "0.15", "offer" => { "code" => "ACME_01", "name" => "Luz", "supplier" => "Acme" }
      )
      expect(Contract.sole.discount_per_year).to eq(30)
    end

    {
      "cents typed as euros" => [ { power_per_day: "0.4", flat_per_kwh: "15" }, "flat_per_kwh" ],
      "a missing energy price" => [ { power_per_day: "0.4" }, "flat_per_kwh" ],
      "prices of another tariff type" => [ { power_per_day: "0.4", flat_per_kwh: "0.2", peak_per_kwh: "0.2" }, "peak_per_kwh" ],
      "an unknown offer" => [ { offer_code: "NOPE" }, "offer_code" ]
    }.each do |description, (params, field)|
      it "rejects a contract with #{description}, and keeps the previous one" do
        id = create_home
        put "/api/homes/#{id}/contract", params: typed_contract, as: :json
        put "/api/homes/#{id}/contract", params:, as: :json

        expect(response).to have_http_status(:unprocessable_content)
        expect(body["errors"].keys).to eq([ field ])
        expect(Contract.sole.flat_per_kwh).to eq("0.2".to_d)
      end
    end

    it "rejects an offer without a price for the home's power" do
      id = create_home(flat_home.merge(contracted_power_kva: "3.45"))
      put "/api/homes/#{id}/contract", params: { offer_code: offer.external_code }, as: :json

      expect(response).to have_http_status(:unprocessable_content)
    end

    it "removes the contract when the power or tariff changes, but not the consumption" do
      id = create_home
      put "/api/homes/#{id}/contract", params: typed_contract, as: :json
      patch "/api/homes/#{id}", params: { yearly_kwh: "2500" }, as: :json
      expect(saved_home["contract"]).to be_present

      patch "/api/homes/#{id}", params: { contracted_power_kva: "3.45" }, as: :json
      expect(body["contract"]).to be_nil
      expect(saved_home["contract"]).to be_nil
    end

    it "removes the contract on request" do
      id = create_home
      put "/api/homes/#{id}/contract", params: typed_contract, as: :json
      delete "/api/homes/#{id}/contract"

      expect(saved_home["contract"]).to be_nil
    end

    it "ranks offers by the saving over the current contract" do
      offer
      id = create_home
      get "/api/homes/#{id}/ranking"
      expect(body).to include("current_cost" => nil)
      expect(body["offers"].sole["yearly_saving"]).to be_nil

      put "/api/homes/#{id}/contract", params: typed_contract.merge(mandatory_services_per_year: "12"), as: :json
      get "/api/homes/#{id}/ranking"

      # 424 + 179.58 + 38.71 + 12 now; 318 + 134.69 + 38.71 - 30 with the offer
      expect(body["current_cost"]["total"]).to eq("654.29")
      expect(body["offers"].sole).to include("code" => "ACME_01", "yearly_saving" => "192.89")
    end
  end

  describe "GET /api/offers" do
    it "lists the offers with a price for a power and tariff type" do
      offer.update!(ends_on: Date.new(2020, 1, 1), indexed: true)
      get "/api/offers", params: { contracted_power_kva: "6.9", tariff_type: "flat" }
      expect(body).to eq([ { "code" => "ACME_01", "name" => "Luz", "supplier" => "Acme", "indexed" => true } ])

      get "/api/offers", params: { contracted_power_kva: "6.9", tariff_type: "two_period" }
      expect(body).to eq([])
    end
  end
end
