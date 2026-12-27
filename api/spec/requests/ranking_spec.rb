require "rails_helper"

RSpec.describe "GET /api/ranking", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:flat_home) { { contracted_power_kva: "6.9", tariff_type: "flat", yearly_kwh: "2000" } }
  let(:two_period_home) do
    { contracted_power_kva: "6.9", tariff_type: "two_period", yearly_kwh_peak: "1200", yearly_kwh_off_peak: "800" }
  end

  before do
    travel_to Time.zone.local(2026, 12, 27, 12)
    Rails.application.load_seed
    ImportRun.create!(status: :succeeded, started_at: 1.day.ago, finished_at: 1.day.ago)
  end

  def create_offer(code, supplier: code, flat: "0.15", two_period: nil, **attributes)
    offer = Supplier.find_or_create_by!(code: supplier, name: supplier).offers.create!(
      external_code: code, name: "Offer #{code}", indexed: false, new_customer_discount: false, **attributes
    )
    price = { contracted_power_kva: "6.9", power_per_day: "0.3", valid_from: Date.new(2026, 12, 1) }
    offer.prices.create!(**price, tariff_type: :flat, flat_per_kwh: flat) if flat
    if two_period
      offer.prices.create!(**price, tariff_type: :two_period, peak_per_kwh: two_period[0], off_peak_per_kwh: two_period[1])
    end
    offer
  end

  def ranking(home = flat_home)
    get "/api/ranking", params: home
    response.parsed_body
  end

  def codes(home = flat_home) = ranking(home)["offers"].pluck("code")

  it "returns the five cheapest offers, cheapest first" do
    %w[0.16 0.12 0.15 0.11 0.14 0.13].each { |price| create_offer("AT_#{price}", flat: price) }

    expect(codes).to eq(%w[AT_0.11 AT_0.12 AT_0.13 AT_0.14 AT_0.15])
    expect(response).to have_http_status(:ok)
  end

  it "describes each offer, with a cost breakdown that adds up" do
    create_offer(
      "ACME_01", supplier: "Acme", new_customer_discount: true, restricted: true, restrictions: "Para sócios",
      ends_on: Date.new(2026, 12, 31), mandatory_services_per_year: 50, discount_per_year: 30
    )

    expect(ranking).to eq(
      "data_date" => "2026-12-26",
      "current_cost" => nil,
      "offers" => [ {
        "code" => "ACME_01", "name" => "Offer ACME_01", "supplier" => "Acme", "tariff_type" => "flat",
        "ends_on" => "2026-12-31", "new_customer_discount" => true, "restricted" => true, "restrictions" => "Para sócios",
        "yearly_cost" => {
          "total" => "511.4", # 318 + 134.69 + 38.71 + 50 - 30
          "energy" => "318.0", "power" => "134.69", "taxes" => "38.71", "mandatory_services" => "50.0", "discounts" => "30.0"
        },
        "yearly_saving" => nil
      } ]
    )
  end

  it "keeps only the best offer of each supplier" do
    create_offer("ACME_01", supplier: "Acme", flat: "0.12")
    create_offer("ACME_02", supplier: "Acme", flat: "0.11")
    create_offer("BRISA_01", flat: "0.13")

    expect(codes).to eq(%w[ACME_02 BRISA_01])
  end

  it "compares flat and two-period prices for a two-period home" do
    create_offer("FLAT", flat: "0.15")
    create_offer("TWO", flat: "0.20", two_period: %w[0.16 0.08])

    expect(ranking(two_period_home)["offers"].pluck("code", "tariff_type")).to eq([ %w[TWO two_period], %w[FLAT flat] ])
  end

  it "ignores two-period prices for a flat home" do
    create_offer("TWO", flat: nil, two_period: %w[0.16 0.08])

    expect(codes).to be_empty
  end

  it "leaves out offers that cannot be joined today or have no fixed price" do
    create_offer("EXPIRED", ends_on: Date.new(2026, 12, 26))
    create_offer("FUTURE", starts_on: Date.new(2026, 12, 28))
    create_offer("INDEXED", indexed: true)
    create_offer("WITHDRAWN").prices.update_all(valid_to: Date.new(2026, 12, 20))
    create_offer("LAST_DAY", starts_on: Date.new(2026, 12, 27), ends_on: Date.new(2026, 12, 27))

    expect(codes).to eq(%w[LAST_DAY])
  end

  it "dates the data by the last import that worked" do
    ImportRun.create!(status: :unchanged, started_at: Time.current, finished_at: Time.current)
    ImportRun.create!(status: :failed, started_at: 1.day.from_now, finished_at: 1.day.from_now)

    expect(ranking["data_date"]).to eq("2026-12-27")
  end

  it "answers 503 before the first import" do
    ImportRun.delete_all
    ranking

    expect(response).to have_http_status(:service_unavailable)
  end

  {
    "an unknown power" => [ { contracted_power_kva: "7" }, "contracted_power_kva" ],
    "an unknown tariff type" => [ { tariff_type: "three_period" }, "tariff_type" ],
    "a missing consumption" => [ { yearly_kwh: nil }, "yearly_kwh" ],
    "a consumption that is not a number" => [ { yearly_kwh: "abc" }, "yearly_kwh" ],
    "a negative consumption" => [ { yearly_kwh: "-1" }, "yearly_kwh" ],
    "a consumption out of range" => [ { yearly_kwh: "100001" }, "yearly_kwh" ],
    "a nested value" => [ { yearly_kwh: { a: 1 } }, "yearly_kwh" ],
    "a two-period home without off-peak consumption" => [ { tariff_type: "two_period", yearly_kwh_peak: "1" }, "yearly_kwh_off_peak" ]
  }.each do |description, (change, field)|
    it "rejects #{description}" do
      body = ranking(flat_home.merge(change))

      expect(response).to have_http_status(:unprocessable_content)
      expect(body["errors"].keys).to eq([ field ])
    end
  end
end
