module Erse
  # Keeps the offers a household can choose on their own: electricity only, not
  # reserved for businesses. Rejects the whole feed if their prices look wrong.
  class HouseholdSelection
    # Wide enough for a price crisis, narrow enough to catch a misplaced decimal
    # comma. On 27 December 2026 energy went from 0.09 to 0.50 and power from
    # 0.06 to 4.49.
    ENERGY_PER_KWH = BigDecimal("0.02")..BigDecimal("0.80")
    POWER_PER_DAY = BigDecimal("0.01")..BigDecimal("10")
    # A discount read as 2 instead of 0.02 would make an offer free.
    DISCOUNTS = {
      discount_per_year: 0..500, power_discount: 0..BigDecimal("0.5"),
      energy_discount: 0..BigDecimal("0.5"), discount_per_kwh: 0..BigDecimal("0.1")
    }.freeze

    def self.call(feed) = new(feed).call

    def initialize(feed)
      @feed = feed
    end

    def call
      offers = @feed.offers.select { |offer| offer.supply == :electricity && offer.segment != :business }
      raise ImplausibleError, "no household electricity offers" if offers.empty?

      offers.each { |offer| check_discounts(offer) }

      codes = offers.to_set(&:code)
      prices = @feed.prices.select { |price| codes.include?(price.offer_code) }
      check_every_offer_has_prices(codes, prices)
      prices.each { |price| check_price(price) }

      Feed.new(offers:, prices:)
    end

    private

    # A price file cut short would otherwise look like withdrawn prices.
    def check_every_offer_has_prices(codes, prices)
      missing = codes - prices.map(&:offer_code)
      raise ImplausibleError, "offers without prices: #{missing.first(10).join(', ')}" if missing.any?
    end

    def check_discounts(offer)
      DISCOUNTS.each do |name, range|
        value = offer.public_send(name)
        raise ImplausibleError, "#{offer.code}: #{name} of #{value.to_s('F')} is out of range" unless range.cover?(value)
      end
    end

    def check_price(price)
      check_range(price, "power per day", price.power_per_day, POWER_PER_DAY)
      price.energy_per_kwh.each { |period, value| check_range(price, "#{period} energy", value, ENERGY_PER_KWH) }
    end

    def check_range(price, label, value, range)
      return if range.cover?(value)

      raise ImplausibleError,
        "#{price.offer_code} at #{price.contracted_power_kva.to_s('F')} kVA: #{label} of #{value.to_s('F')} is out of range"
    end
  end
end
