module Erse
  # Yearly amounts are in euros with VAT. power_discount and energy_discount are
  # fractions of the price: 0.02 is 2%. discount_per_kwh is in euros without VAT.
  # Discounts for new customers are included.
  Offer = Data.define(
    :code, :supplier_code, :name, :segment, :supply, :indexed, :new_customer_discount, :starts_on, :ends_on,
    :restricted, :restrictions,
    :mandatory_services_per_year, :discount_per_year, :power_discount, :energy_discount, :discount_per_kwh
  )
end
