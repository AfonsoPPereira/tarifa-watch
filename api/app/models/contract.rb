# What a home pays now. Prices are a copy, even when picked from an offer: they
# must not change when the supplier changes the offer for new customers.
class Contract < ApplicationRecord
  ENERGY_COLUMNS = %i[flat_per_kwh peak_per_kwh off_peak_per_kwh].freeze

  belongs_to :home
  belongs_to :offer, optional: true

  # Wide limits, enough to catch cents typed as euros.
  validates :power_per_day, numericality: { greater_than: 0, less_than_or_equal_to: 10 }
  validates :mandatory_services_per_year, numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 5000 }
  ENERGY_COLUMNS.each do |column|
    validates column, numericality: { greater_than: 0, less_than_or_equal_to: 1 }, if: -> { energy_columns.include?(column) }
    validates column, absence: true, unless: -> { energy_columns.include?(column) }
  end

  def self.from_offer(offer, home:)
    price = offer.prices.current.find_by(
      contracted_power_kva: home.contracted_power_kva, tariff_type: home.tariff_type
    )
    return unless price

    new(
      home:, offer:,
      **price.slice(:power_per_day, *ENERGY_COLUMNS),
      **offer.slice(:mandatory_services_per_year, :discount_per_year, :power_discount, :energy_discount, :discount_per_kwh)
    )
  end

  def yearly_cost(date:)
    Tariffs::YearlyCost.call(
      profile: Tariffs::Profile.new(contracted_power_kva: home.contracted_power_kva, yearly_kwh: home.consumption),
      price: Tariffs::Price.from(self, self, periods: home.consumption.keys),
      rules: Tariffs::Rules.on(date)
    )
  end

  private

  def energy_columns
    HomeDetails::CONSUMPTION.fetch(home.tariff_type).keys.map { |period| :"#{period}_per_kwh" }
  end
end
