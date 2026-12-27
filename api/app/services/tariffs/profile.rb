module Tariffs
  # yearly_kwh uses the periods of the tariff type, like Erse::Price: { flat: },
  # { peak:, off_peak: } or { peak:, mid:, off_peak: }.
  Profile = Data.define(:contracted_power_kva, :yearly_kwh)
end
