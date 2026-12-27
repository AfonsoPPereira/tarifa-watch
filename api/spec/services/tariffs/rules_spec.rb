require "rails_helper"

RSpec.describe Tariffs::Rules do
  before { Rails.application.load_seed }

  it "loads the values of a date, with the network prices by contracted power" do
    expect(described_class.on(Date.new(2026, 12, 31))).to have_attributes(
      vat_standard: "0.23".to_d, media_per_month: "2.85".to_d,
      network_power_per_day: { "1.15".to_d => "0.0573".to_d, "2.3".to_d => "0.1145".to_d, "3.45".to_d => "0.1718".to_d }
    )
  end

  it "switches to the new network prices on the day they start" do
    expect(described_class.on(Date.new(2027, 1, 1)).network_power_per_day["3.45".to_d]).to eq("0.1618".to_d)
  end

  it "refuses a date without rules" do
    expect { described_class.on(Date.new(2025, 12, 31)) }.to raise_error(KeyError)
  end

  it "refuses to work with a missing rule" do
    TaxRule.where(kind: "excise_per_kwh").delete_all

    expect { described_class.on(Date.new(2026, 12, 31)) }.to raise_error(KeyError, /excise_per_kwh/)
  end

  it "can be seeded again without duplicates" do
    expect { Rails.application.load_seed }.not_to change(TaxRule, :count)
  end
end
