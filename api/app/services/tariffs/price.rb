module Tariffs
  # Prices are without VAT. The services and discounts are those of Erse::Offer.
  Price = Data.define(
    :power_per_day, :energy_per_kwh, :mandatory_services_per_year,
    :discount_per_year, :power_discount, :energy_discount, :discount_per_kwh
  ) do
    def initialize(
      power_per_day:, energy_per_kwh:, mandatory_services_per_year: 0,
      discount_per_year: 0, power_discount: 0, energy_discount: 0, discount_per_kwh: 0
    )
      super
    end
  end
end
