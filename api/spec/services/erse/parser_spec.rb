require "rails_helper"

RSpec.describe Erse::Parser do
  subject(:feed) { described_class.call(erse_zip) }

  def offer(code) = feed.offers.find { |offer| offer.code == code }
  def prices(code) = feed.prices.select { |price| price.offer_code == code }

  describe "offers" do
    it "reads every offer in the file" do
      expect(feed.offers.map(&:code)).to eq(%w[ACME_01 ACME_02 BRISA_01 BRISA_02])
    end

    it "maps the columns of an open-ended offer" do
      expect(offer("ACME_01")).to have_attributes(
        supplier_code: "ACME", name: "Luz Simples", segment: :residential, supply: :electricity,
        indexed: false, new_customer_discount: false, starts_on: Date.new(2026, 10, 1), ends_on: nil
      )
    end

    it "maps flags, end dates and names with quotation marks, which ERSE does not escape" do
      expect(offer("ACME_02")).to have_attributes(
        name: 'Plano "Verde", Luz e Gás', segment: :all, supply: :dual,
        indexed: true, new_customer_discount: true, ends_on: Date.new(2026, 12, 31)
      )
    end

    it "adds up discounts and reads empty amounts as zero" do
      expect(offer("ACME_01")).to have_attributes(
        mandatory_services_per_year: BigDecimal("83.88"), discount_per_year: BigDecimal("30.684"),
        power_discount: BigDecimal("0.02"), energy_discount: BigDecimal("0.03"), discount_per_kwh: BigDecimal("0.00002")
      )
      expect(offer("BRISA_01")).to have_attributes(mandatory_services_per_year: 0, discount_per_year: 0)
    end

    it "reads who can join" do
      expect(offer("ACME_01")).to have_attributes(restricted: true, restrictions: "Para sócios")
      expect(offer("BRISA_01")).to have_attributes(restricted: false, restrictions: nil)
    end

    it "accepts an empty start date" do
      expect(offer("BRISA_02")).to have_attributes(supply: :gas, starts_on: nil)
    end
  end

  describe "electricity prices" do
    it "reads flat and two-period prices as exact decimals" do
      expect(prices("ACME_01").last).to have_attributes(
        contracted_power_kva: BigDecimal("6.9"), tariff_type: :two_period, power_per_day: BigDecimal("0.3318"),
        energy_per_kwh: { peak: BigDecimal("0.2085"), off_peak: BigDecimal("0.1143") }
      )
      expect(prices("ACME_01").first.energy_per_kwh).to eq(flat: BigDecimal("0.1711"))
    end

    it "reads three-period prices" do
      expect(prices("BRISA_01").first).to have_attributes(
        tariff_type: :three_period,
        energy_per_kwh: { peak: BigDecimal("0.2553"), mid: BigDecimal("0.1747"), off_peak: BigDecimal("0.1143") }
      )
    end

    it "keeps the electricity part of a row that also has gas prices" do
      expect(prices("ACME_02").map(&:contracted_power_kva)).to eq([ BigDecimal("1.15") ])
    end

    it "leaves out rows priced at zero, which would rank as the cheapest offers" do
      expect(prices("BRISA_01").map(&:contracted_power_kva)).to eq([ BigDecimal("27.6") ])
    end

    it "leaves out gas prices" do
      expect(prices("BRISA_02") + prices("CURLIS")).to be_empty
    end
  end

  describe "broken files" do
    def expect_failure(message, **files)
      expect { described_class.call(erse_zip(**files)) }.to raise_error(Erse::FormatError, message)
    end

    def conditions = erse_csv("CondComerciais.csv")
    def price_rows = erse_csv("Precos_ELEGN.csv")

    it "rejects something that is not a zip" do
      expect { described_class.call("<html></html>") }.to raise_error(Erse::FormatError, /not a valid zip/)
    end

    it "rejects a truncated zip" do
      expect { described_class.call(erse_zip[0, 400]) }.to raise_error(Erse::FormatError, /not a valid zip/)
    end

    it "names the missing file" do
      expect_failure(/Precos_ELEGN.csv is missing/, prices: nil)
    end

    it "names the missing column" do
      expect_failure(/Precos_ELEGN.csv: missing columns: Pot_Cont/, prices: price_rows.sub("Pot_Cont", "Potencia"))
    end

    it "rejects a file that is not UTF-8" do
      expect_failure(/CondComerciais.csv: not valid UTF-8/, conditions: conditions.encode("ISO-8859-1", undef: :replace))
    end

    it "rejects a file with no offers" do
      expect_failure(/CondComerciais.csv: no rows/, conditions: conditions.lines.first)
    end

    it "rejects a file with no electricity prices" do
      expect_failure(/no electricity prices/, prices: price_rows.lines.values_at(0, -1).join)
    end

    it "gives the line and column of a bad number" do
      expect_failure(/Precos_ELEGN.csv line 2: TF: .*"0.1917"/, prices: price_rows.sub("0,1917", "0.1917"))
    end

    it "gives the line and column of a bad date" do
      expect_failure(/CondComerciais.csv line 4: Data fim: .*"31\/02\/2027"/, conditions: conditions.sub("15/01/2027", "31/02/2027"))
    end

    it "rejects an unknown value in a coded column" do
      expect_failure(/line 2: Segmento: .*"Casa"/, conditions: conditions.sub(";Dom;", ";Casa;"))
    end

    it "rejects a price with a missing energy term" do
      expect_failure(/line 4: TVV\|TVC: .*nil/, prices: price_rows.sub("0,2085;0,1143", "0,2085;"))
    end

    it "rejects a repeated offer" do
      expect_failure(/repeated offer ACME_01/, conditions: conditions + conditions.lines[1])
    end

    it "rejects a repeated price" do
      expect_failure(/repeated price for ACME_01/, prices: price_rows + price_rows.lines[1])
    end

    it "rejects an electricity price without an offer" do
      expect_failure(/unknown offer ACME_99/, prices: price_rows.sub("ACME_01", "ACME_99"))
    end

    it "rejects a row cut short" do
      expect_failure(/Precos_ELEGN.csv line 12: expected 12 fields, got 3/, prices: price_rows + "ACME;3,45;\r\n")
    end
  end
end
