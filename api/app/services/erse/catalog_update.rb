module Erse
  # Makes the stored offers match a feed, writing only what differs. Must run
  # inside a transaction.
  #
  # ::Offer is the stored model. Erse::Offer is a row of the file.
  class CatalogUpdate
    ENERGY_COLUMNS = {
      flat: :flat_per_kwh, peak: :peak_per_kwh, mid: :mid_per_kwh, off_peak: :off_peak_per_kwh
    }.freeze
    PRICE_COLUMNS = [ :power_per_day, *ENERGY_COLUMNS.values ].freeze

    def self.call(feed, on:) = new(feed, on:).call

    def initialize(feed, on:)
      @feed = feed
      @date = on
    end

    def call
      update_suppliers
      update_offers
      update_prices
    end

    private

    def update_suppliers
      rows = @feed.offers.map(&:supplier_code).uniq.map { |code| { code:, name: SupplierNames.for(code) } }
      Supplier.upsert_all(rows, unique_by: :code)
    end

    # upsert_all leaves updated_at alone when no value changed.
    def update_offers
      supplier_ids = Supplier.pluck(:code, :id).to_h
      rows = @feed.offers.map do |offer|
        {
          supplier_id: supplier_ids.fetch(offer.supplier_code), external_code: offer.code,
          **offer.to_h.slice(:name, :indexed, :new_customer_discount, :starts_on, :ends_on)
        }
      end
      ::Offer.upsert_all(rows, unique_by: :external_code)
    end

    def update_prices
      incoming = incoming_prices
      current = OfferPrice.current.index_by { |price| [ price.offer_id, price.contracted_power_kva, price.tariff_type ] }

      outdated = current.reject { |key, price| incoming[key] == price.attributes.symbolize_keys.slice(*PRICE_COLUMNS) }
      OfferPrice.where(id: outdated.values.map(&:id)).update_all(valid_to: @date, updated_at: Time.current)

      added = incoming.except(*(current.keys - outdated.keys)).map do |(offer_id, contracted_power_kva, tariff_type), values|
        { offer_id:, contracted_power_kva:, tariff_type:, valid_from: @date, **values }
      end
      OfferPrice.insert_all!(added) if added.any?
    end

    def incoming_prices
      offer_ids = ::Offer.pluck(:external_code, :id).to_h
      @feed.prices.to_h do |price|
        energy = ENERGY_COLUMNS.to_h { |period, column| [ column, price.energy_per_kwh[period] ] }
        [
          [ offer_ids.fetch(price.offer_code), price.contracted_power_kva, price.tariff_type.to_s ],
          { power_per_day: price.power_per_day, **energy }
        ]
      end
    end
  end
end
