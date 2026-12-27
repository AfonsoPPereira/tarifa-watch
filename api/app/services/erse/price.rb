module Erse
  # Electricity price of an offer for one contracted power and tariff type.
  # `energy_per_kwh` is keyed by period, for example { peak:, off_peak: }.
  Price = Data.define(:offer_code, :contracted_power_kva, :tariff_type, :power_per_day, :energy_per_kwh)
end
