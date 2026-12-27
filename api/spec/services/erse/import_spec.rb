require "rails_helper"

RSpec.describe Erse::Import do
  include ActiveSupport::Testing::TimeHelpers

  let(:conditions) { erse_csv("CondComerciais.csv") }
  let(:prices) { erse_csv("Precos_ELEGN.csv") }

  def import(**files)
    Tempfile.create(binmode: true) do |file|
      file.write(erse_zip(**files))
      file.flush
      described_class.from_file(file.path)
    end
  end

  def catalog
    [ Supplier, Offer, OfferPrice ].map { |model| model.order(:id).map(&:attributes) }
  end

  # Adds a second household offer, ACME_03, with the prices of ACME_01.
  def with_second_offer
    {
      conditions: conditions + conditions.lines[1].sub("ACME_01", "ACME_03"),
      prices: prices + prices.lines[1..3].join.gsub("ACME_01", "ACME_03")
    }
  end

  before { travel_to Time.zone.local(2026, 12, 27, 8) }

  describe "a first import" do
    it "stores household electricity offers only" do
      run = import

      expect(run).to have_attributes(status: "succeeded", offers_count: 1, prices_count: 3, error: nil)
      expect(Offer.sole).to have_attributes(
        external_code: "ACME_01", name: "Luz Simples", indexed: false, new_customer_discount: false,
        starts_on: Date.new(2026, 10, 1), ends_on: nil,
        mandatory_services_per_year: BigDecimal("83.88"), power_discount: BigDecimal("0.02")
      )
      expect(Supplier.sole).to have_attributes(code: "ACME", name: "ACME")
    end

    it "stores the prices with the date they were first seen" do
      import

      expect(OfferPrice.two_period_tariff.sole).to have_attributes(
        contracted_power_kva: BigDecimal("6.9"), power_per_day: BigDecimal("0.3318"),
        peak_per_kwh: BigDecimal("0.2085"), off_peak_per_kwh: BigDecimal("0.1143"),
        flat_per_kwh: nil, valid_from: Date.new(2026, 12, 27), valid_to: nil
      )
    end

    it "gives known suppliers a display name" do
      import(conditions: conditions.sub("ACME;ACME_01", "EDPC;ACME_01"))

      expect(Supplier.sole.name).to eq("EDP Comercial")
    end
  end

  describe "a repeated import" do
    it "does nothing when the file is the same" do
      import
      before = catalog
      travel 1.day

      expect(import.status).to eq("unchanged")
      expect(catalog).to eq(before)
    end

    it "changes no row when a different file has the same offers" do
      long_price = prices.sub("0,1711", "0,156076161377726")
      import(prices: long_price)
      before = catalog
      travel 1.day

      expect(import(prices: long_price + "\r\n").status).to eq("succeeded")
      expect(catalog).to eq(before)
    end

    it "imports an older file again after a different one" do
      import
      import(prices: prices.sub("0,1711", "0,1800"))

      expect(import.status).to eq("succeeded")
      expect(OfferPrice.current.flat_tariff.pluck(:flat_per_kwh)).to all(eq(BigDecimal("0.1711")))
    end
  end

  describe "changes between files" do
    it "keeps the old price when a price changes" do
      import
      travel 1.day
      import(prices: prices.sub("0,1711", "0,1800"))

      history = OfferPrice.flat_tariff.where(contracted_power_kva: BigDecimal("3.45")).order(:id)
      expect(history.pluck(:flat_per_kwh, :valid_from, :valid_to)).to eq([
        [ BigDecimal("0.1711"), Date.new(2026, 12, 27), Date.new(2026, 12, 28) ],
        [ BigDecimal("0.18"), Date.new(2026, 12, 28), nil ]
      ])
      expect(OfferPrice.count).to eq(4)
    end

    it "updates the details of an offer in place" do
      import
      import(conditions: conditions.sub("Luz Simples", "Luz Nova"))

      expect(Offer.sole.name).to eq("Luz Nova")
      expect(OfferPrice.count).to eq(3)
    end

    it "closes the prices of an offer that left the file, and reopens them if it returns" do
      import(**with_second_offer)
      withdrawn = Offer.find_by!(external_code: "ACME_03")
      travel 1.day
      import
      expect(withdrawn.prices.current).to be_empty
      expect(withdrawn.prices.count).to eq(3)

      travel 1.day
      import(**with_second_offer)
      expect(withdrawn.prices.current.pluck(:valid_from).uniq).to eq([ Date.new(2026, 12, 29) ])
    end
  end

  describe "a bad file" do
    before { import }

    def expect_rejection(error, message, **files)
      before = catalog

      expect { import(**files) }.to raise_error(error, message)
      expect(catalog).to eq(before)
      expect(ImportRun.order(:id).last).to have_attributes(
        status: "failed", error: match(message), checksum: be_present, finished_at: be_present, offers_count: nil
      )
    end

    it "keeps the last good data when the file is malformed" do
      expect_rejection(Erse::FormatError, /TF/, prices: prices.sub("0,1917", "abc"))
    end

    it "rejects energy prices out of range" do
      expect_rejection(Erse::ImplausibleError, /ACME_01 at 3.45 kVA: flat energy of 1.711/, prices: prices.sub("0,1711", "1,711"))
    end

    it "rejects power prices out of range" do
      expect_rejection(Erse::ImplausibleError, /power per day of 19.17/, prices: prices.sub("0,1917", "19,17"))
    end

    it "rejects discounts out of range" do
      expect_rejection(Erse::ImplausibleError, /ACME_01: power_discount of 2.0/, conditions: conditions.sub(";0,02;", ";2;"))
    end

    it "rejects a file with no household offers" do
      expect_rejection(Erse::ImplausibleError, /no household/, conditions: conditions.sub(";Dom;", ";Ndom;"))
    end

    it "rejects a price file cut short between rows" do
      expect_rejection(
        Erse::ImplausibleError, /offers without prices: ACME_03/, **with_second_offer, prices: prices
      )
    end

    it "rolls back when saving fails halfway" do
      allow(OfferPrice).to receive(:insert_all!).and_raise(ActiveRecord::StatementInvalid, "disk full")

      expect_rejection(
        ActiveRecord::StatementInvalid, /disk full/,
        conditions: conditions.sub("Luz Simples", "Luz Nova"), prices: prices.sub("0,1711", "0,1800")
      )
    end
  end

  describe ".daily" do
    it "downloads and imports the current file" do
      allow(Erse::Downloader).to receive(:call).and_return(erse_zip)

      expect(described_class.daily.status).to eq("succeeded")
    end

    it "contacts ERSE once a day, even after a failure" do
      allow(Erse::Downloader).to receive(:call).and_raise(Erse::DownloadError, "timed out")
      expect { described_class.daily }.to raise_error(Erse::DownloadError)

      expect(described_class.daily).to be_nil
      expect(Erse::Downloader).to have_received(:call).once
      expect(ImportRun.sole).to have_attributes(status: "failed", error: /timed out/, checksum: nil)
    end

    it "runs again the next day in Lisbon" do
      allow(Erse::Downloader).to receive(:call).and_return(erse_zip)
      described_class.daily
      travel_to Time.zone.local(2026, 12, 28, 0, 5)

      expect(described_class.daily.status).to eq("unchanged")
    end
  end
end
