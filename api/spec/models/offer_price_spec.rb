require "rails_helper"

RSpec.describe OfferPrice do
  let(:offer) do
    supplier = Supplier.create!(code: "ACME", name: "Acme")
    supplier.offers.create!(external_code: "ACME_01", name: "Luz", indexed: false, new_customer_discount: false)
  end
  let(:attributes) do
    { contracted_power_kva: 6.9, tariff_type: :flat, power_per_day: 0.3, flat_per_kwh: 0.17, valid_from: Date.new(2026, 12, 27) }
  end

  it "allows one current price per power and tariff type" do
    offer.prices.create!(attributes)

    expect { offer.prices.create!(attributes) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "refuses energy prices that do not match the tariff type" do
    expect { offer.prices.create!(attributes.merge(tariff_type: :two_period)) }
      .to raise_error(ActiveRecord::StatementInvalid, /offer_prices_energy_matches_tariff/)
  end
end
