module Tariffs
  # Prices are without VAT. The services and discounts are those of Erse::Offer.
  Price = Data.define(
    :power_per_day, :energy_per_kwh, :mandatory_services_per_year,
    :discount_per_year, :power_discount, :energy_discount, :discount_per_kwh
  ) do
    # prices has power_per_day and a column per period; terms has the services and
    # discounts. A contract is both, an offer keeps them apart.
    def self.from(prices, terms, periods:)
      new(
        power_per_day: prices.power_per_day,
        energy_per_kwh: periods.to_h { |period| [ period, prices.public_send("#{period}_per_kwh") ] },
        **(members - [ :power_per_day, :energy_per_kwh ]).to_h { |name| [ name, terms.public_send(name) ] }
      )
    end

    def initialize(
      power_per_day:, energy_per_kwh:, mandatory_services_per_year: 0,
      discount_per_year: 0, power_discount: 0, energy_discount: 0, discount_per_kwh: 0
    )
      super
    end
  end
end
