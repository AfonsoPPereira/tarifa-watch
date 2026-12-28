require "rails_helper"

RSpec.describe DemoData do
  before { Rails.application.load_seed }

  let(:home) { User.find_by!(email: described_class::EMAIL).homes.sole }

  it "creates an account whose first alert is due" do
    described_class.load

    expect(User.authenticate_by(email: described_class::EMAIL, password: described_class::PASSWORD)).to be_present
    expect(SavingsAlert.call(home).yearly_saving).to be > 50
  end

  it "has 5 offers to rank for every contracted power and tariff" do
    described_class.load

    consumptions = [ { flat: 3500.to_d }, { peak: 2000.to_d, off_peak: 1500.to_d } ]
    HomeDetails::POWERS.product(consumptions).each do |contracted_power_kva, yearly_kwh|
      expect(Tariffs::Ranking.call(contracted_power_kva:, yearly_kwh:, date: Date.current).size).to eq(5)
    end
  end

  it "leaves the day's download from ERSE available, which then replaces the invented offers" do
    described_class.load
    allow(Erse::Downloader).to receive(:call).and_return(erse_zip)

    expect(Erse::Import.daily).to be_succeeded
    demo_offers = Offer.where(external_code: described_class::OFFERS.map { |row| "#{row[:supplier_code]}: #{row[:name]}" })
    expect(demo_offers.count).to eq(7)
    expect(OfferPrice.current.where(offer: demo_offers)).to be_empty
  end

  it "never touches a database that has offers" do
    described_class.load

    expect { described_class.load }.to raise_error(described_class::Error, /already has offers/)
    expect([ Offer.count, User.count, ImportRun.count ]).to eq([ 7, 1, 1 ])
  end

  it "refuses to run in production" do
    allow(Rails.env).to receive(:production?).and_return(true)

    expect { described_class.load }.to raise_error(described_class::Error, /production/)
    expect(User.count).to eq(0)
  end
end
