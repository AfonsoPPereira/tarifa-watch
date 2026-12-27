require "rails_helper"

RSpec.describe Tariffs::YearlyCost do
  # Round numbers, so that every expected value can be checked by hand.
  let(:rules) do
    Tariffs::Rules.new(
      vat_standard: "0.23".to_d, vat_reduced: "0.06".to_d,
      reduced_vat_kwh_per_30_days: 200.to_d, reduced_vat_max_kva: "6.9".to_d,
      excise_per_kwh: "0.001".to_d, media_per_month: 3.to_d, media_min_yearly_kwh: 400.to_d,
      network_power_per_day: { "3.45".to_d => "0.1".to_d }
    )
  end

  def cost(kva:, kwh:, energy:, power: "0.3", **price)
    described_class.call(
      profile: Tariffs::Profile.new(contracted_power_kva: kva.to_d, yearly_kwh: kwh),
      price: Tariffs::Price.new(power_per_day: power.to_d, energy_per_kwh: energy.transform_values(&:to_d), **price),
      rules:
    )
  end

  def flat(kwh, **options)
    cost(kva: "6.9", kwh: { flat: kwh }, energy: { flat: "0.2" }, **options)
  end

  it "adds up every part of the bill" do
    result = flat(2000, mandatory_services_per_year: "50.004".to_d)

    expect(result).to have_attributes(
      energy: "424".to_d,       # 2000 * 0.2 * 1.06
      power: "134.69".to_d,     # 0.3 * 365 * 1.23
      taxes: "40.62".to_d,      # 2 * 1.23 + 36 * 1.06
      mandatory_services: "50".to_d,
      total: "649.31".to_d
    )
  end

  it "charges standard VAT above 200 kWh per 30 days" do
    # 200 * 365 / 30 = 2433.33 kWh at 6%, the other 2566.67 at 23%
    expect(flat(5000).energy).to eq("1147.27".to_d)
  end

  it "charges standard VAT on all energy above 6.9 kVA" do
    expect(flat(2000, kva: "10.35").energy).to eq("492".to_d)
  end

  it "splits the reduced VAT between periods by consumption" do
    result = cost(kva: "6.9", kwh: { peak: 3000, off_peak: 2000 }, energy: { peak: "0.2", off_peak: "0.1" })

    # net 800, of which 2433.33 / 5000 at 6%
    expect(result.energy).to eq("917.81".to_d)
  end

  it "applies reduced VAT to the network part of the power price up to 3.45 kVA" do
    result = cost(kva: "3.45", kwh: { flat: 2000 }, energy: { flat: "0.2" })

    expect(result.power).to eq("128.48".to_d) # 36.5 * 1.06 + 73 * 1.23
  end

  it "never applies reduced VAT to more than the power price" do
    result = cost(kva: "3.45", kwh: { flat: 2000 }, energy: { flat: "0.2" }, power: "0.05")

    expect(result.power).to eq("19.35".to_d) # 18.25 * 1.06
  end

  it "waives the media contribution below 400 kWh a year" do
    expect(flat(399).taxes).to eq("0.49".to_d)
    expect(flat(400).taxes).to eq("38.65".to_d)
  end

  it "handles a home without consumption" do
    expect(flat(0)).to have_attributes(energy: 0, power: "134.69".to_d, taxes: 0)
  end

  it "subtracts yearly, percentage and per kWh discounts" do
    result = flat(
      2000, discount_per_year: 10.to_d, power_discount: "0.1".to_d,
      energy_discount: "0.05".to_d, discount_per_kwh: "0.001".to_d
    )

    # 10 + 109.5 * 0.1 * 1.23 + (400 * 0.05 + 2000 * 0.001) * 1.06
    expect(result.discounts).to eq("46.79".to_d)
    expect(result.total).to eq(flat(2000).total - "46.79".to_d)
  end

  it "refuses consumption periods that do not match the prices" do
    expect { cost(kva: "6.9", kwh: { flat: 2000 }, energy: { peak: "0.2", off_peak: "0.1" }) }
      .to raise_error(ArgumentError, /do not match/)
  end

  # Totals given by simuladorprecos.erse.pt on 27 December 2026.
  describe "against the ERSE simulator" do
    before { Rails.application.load_seed }

    JSON.parse(Rails.root.join("spec/fixtures/files/erse/simulator_results.json").read, decimal_class: BigDecimal).each do |row|
      it "matches #{row["offer"]} at #{row["kva"].to_s("F")} kVA with #{row["kwh"].values.join("/")} kWh" do
        price = row["price"].symbolize_keys
        result = described_class.call(
          profile: Tariffs::Profile.new(contracted_power_kva: row["kva"], yearly_kwh: row["kwh"].symbolize_keys),
          price: Tariffs::Price.new(**price, energy_per_kwh: price[:energy_per_kwh].symbolize_keys),
          rules: Tariffs::Rules.on(Date.new(2026, 12, 27))
        )

        # discount_per_kwh, counted twice by the simulator, explains up to 0.20
        expect(result.total).to be_within("0.25".to_d).of(row["total"])
      end
    end
  end
end
