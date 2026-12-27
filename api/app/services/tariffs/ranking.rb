module Tariffs
  # The cheapest offers for a home, at most one per supplier. Without that limit,
  # variants of the same offer take most of the places.
  #
  # Indexed offers are left out: their yearly cost depends on future market prices.
  class Ranking
    SIZE = 5

    Entry = Data.define(:offer, :tariff_type, :cost)

    # yearly_kwh is { flat: } or { peak:, off_peak: }.
    def self.call(contracted_power_kva:, yearly_kwh:, date:) = new(contracted_power_kva:, yearly_kwh:, date:).call

    def initialize(contracted_power_kva:, yearly_kwh:, date:)
      @contracted_power_kva = contracted_power_kva
      @date = date
      @rules = Rules.on(date)
      # A home that knows its two-period consumption can also use a flat tariff.
      @consumption = { "flat" => { flat: yearly_kwh.values.sum } }
      @consumption["two_period"] = yearly_kwh if yearly_kwh.key?(:peak)
    end

    def call
      prices.map { |price| entry(price) }
        .sort_by { |entry| [ entry.cost.total, entry.offer.external_code, entry.tariff_type ] }
        .uniq { |entry| entry.offer.supplier_id }
        .first(SIZE)
    end

    private

    def prices
      OfferPrice.current
        .where(contracted_power_kva: @contracted_power_kva, tariff_type: @consumption.keys)
        .joins(:offer).merge(Offer.where(indexed: false).available_on(@date))
        .includes(offer: :supplier)
    end

    def entry(price)
      yearly_kwh = @consumption.fetch(price.tariff_type)
      cost = YearlyCost.call(
        profile: Profile.new(contracted_power_kva: @contracted_power_kva, yearly_kwh:),
        price: Price.new(
          power_per_day: price.power_per_day,
          energy_per_kwh: yearly_kwh.to_h { |period, _| [ period, price.public_send("#{period}_per_kwh") ] },
          **price.offer.slice(
            :mandatory_services_per_year, :discount_per_year, :power_discount, :energy_discount, :discount_per_kwh
          ).symbolize_keys
        ),
        rules: @rules
      )
      Entry.new(offer: price.offer, tariff_type: price.tariff_type, cost:)
    end
  end
end
