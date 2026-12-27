module Erse
  # Turns the bytes of the ERSE zip into a Feed, or raises FormatError. It never
  # returns part of a file: one bad value rejects the whole file.
  #
  # Gas prices are ignored. Dual and business offers are kept and labelled, so
  # that the import decides what to use.
  class Parser
    OFFERS_FILE = "CondComerciais.csv"
    PRICES_FILE = "Precos_ELEGN.csv"

    SEGMENTS = { "Dom" => :residential, "Ndom" => :business, "Tod" => :all }.freeze
    SUPPLIES = { "ELE" => :electricity, "GN" => :gas, "DUAL" => :dual }.freeze
    TARIFF_TYPES = { "1" => :flat, "2" => :two_period, "3" => :three_period }.freeze
    YES_NO = { "S" => true, "N" => false }.freeze

    # Each discount has a column for all customers and one for new customers.
    DISCOUNT_COLUMNS = {
      discount_per_year: [ "ReembFixo (€/ano)", "DescontNovoCliente_c/IVA (€/ano)" ],
      power_discount: [ "ReembTF_ELE (%)", "Desc. TF_ELE (%) - Novo Cliente" ],
      energy_discount: [ "ReembTW_ELE (%)", "Desc. TW_ELE (%) - Novo Cliente" ],
      discount_per_kwh: [ "ReembW_ELE (€/kWh)", "Desc. W_ELE (€/kWh) - Novo Cliente" ]
    }.freeze

    OFFER_COLUMNS = [
      "COM", "COD_Proposta", "NomeProposta", "Segmento", "Fornecimento",
      "FiltroPrecosIndex_ELE", "FiltroNovosClientes", "Data ini", "Data fim",
      "FiltroRestrições", "TxTRestricoesAdic",
      "CustoServicos_c/IVA (€/ano)", *DISCOUNT_COLUMNS.values.flatten
    ].freeze

    # The same column means a different period depending on the tariff type.
    ENERGY_COLUMNS = {
      flat: { flat: "TV|TVFV|TVP" },
      two_period: { peak: "TV|TVFV|TVP", off_peak: "TVV|TVC" },
      three_period: { peak: "TV|TVFV|TVP", mid: "TVV|TVC", off_peak: "TVVz" }
    }.freeze
    ELECTRICITY_COLUMNS = [ "TF", "TV|TVFV|TVP", "TVV|TVC", "TVVz" ].freeze
    PRICE_COLUMNS = [ "COD_Proposta", "Pot_Cont", "Contagem", *ELECTRICITY_COLUMNS ].freeze

    def self.call(bytes) = new(bytes).call

    def initialize(bytes)
      @archive = Archive.new(bytes)
    end

    def call
      offers = parse_offers
      Feed.new(offers:, prices: parse_prices(offers.to_set(&:code)))
    end

    private

    def parse_offers
      seen = Set.new
      table(OFFERS_FILE, OFFER_COLUMNS).map do |row|
        offer = build_offer(row)
        row.fail!("repeated offer #{offer.code}") unless seen.add?(offer.code)
        offer
      end
    end

    def parse_prices(offer_codes)
      seen = Set.new
      prices = table(PRICES_FILE, PRICE_COLUMNS).map do |row|
        next if ELECTRICITY_COLUMNS.all? { |column| row.blank?(column) }

        price = build_price(row)
        row.fail!("unknown offer #{price.offer_code}") unless offer_codes.include?(price.offer_code)
        key = [ price.offer_code, price.contracted_power_kva, price.tariff_type ]
        row.fail!("repeated price for #{key.join(', ')}") unless seen.add?(key)
        price unless not_offered?(price)
      end.compact
      raise FormatError, "#{PRICES_FILE}: no electricity prices" if prices.empty?

      prices
    end

    def build_offer(row)
      Offer.new(
        code: row.text("COD_Proposta"),
        supplier_code: row.text("COM"),
        name: row.text("NomeProposta"),
        segment: row.code("Segmento", SEGMENTS),
        supply: row.code("Fornecimento", SUPPLIES),
        indexed: row.code("FiltroPrecosIndex_ELE", YES_NO),
        new_customer_discount: row.code("FiltroNovosClientes", YES_NO),
        starts_on: row.optional_date("Data ini"),
        ends_on: row.optional_date("Data fim"),
        restricted: row.code("FiltroRestrições", YES_NO),
        restrictions: row.optional_text("TxTRestricoesAdic"),
        mandatory_services_per_year: row.decimal_or_zero("CustoServicos_c/IVA (€/ano)"),
        **DISCOUNT_COLUMNS.transform_values { |columns| columns.sum { |column| row.decimal_or_zero(column) } }
      )
    end

    def build_price(row)
      tariff_type = row.code("Contagem", TARIFF_TYPES)
      Price.new(
        offer_code: row.text("COD_Proposta"),
        contracted_power_kva: row.decimal("Pot_Cont"),
        tariff_type:,
        power_per_day: row.decimal("TF"),
        energy_per_kwh: ENERGY_COLUMNS.fetch(tariff_type).transform_values { |column| row.decimal(column) }
      )
    end

    # Some suppliers fill in zeros for combinations they do not sell.
    def not_offered?(price)
      price.power_per_day.zero? && price.energy_per_kwh.values.all?(&:zero?)
    end

    def table(name, columns)
      Table.new(name, @archive.read(name), columns:)
    end
  end
end
