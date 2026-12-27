# Safe to run again: `bin/rails db:seed` adds new rules and updates existing ones.
#
# Sources:
# - ERSE simulator manual, June 2026: VAT, excise, media contribution
# - ERSE, "Aplicação do IVA na fatura de eletricidade": VAT per component
# - ERSE tariff tables of December 2025 and December 2026: network access prices
# - ERSE, "Compreender a fatura": no media contribution below 400 kWh a year
#
# 2026-01-01 is the first date this app covers, not when each rule became law.
start = Date.new(2026, 1, 1)
rules = {
  vat_standard: "0.23",
  vat_reduced: "0.06",
  reduced_vat_kwh_per_30_days: "200",
  reduced_vat_max_kva: "6.9",
  excise_per_kwh: "0.001",
  media_per_month: "2.85",
  media_min_yearly_kwh: "400"
}.map { |kind, value| { kind:, value:, valid_from: start, valid_to: nil } }

network_power_per_day = {
  [ start, Date.new(2027, 1, 1) ] => { "1.15" => "0.0573", "2.3" => "0.1145", "3.45" => "0.1718" },
  [ Date.new(2027, 1, 1), nil ] => { "1.15" => "0.0539", "2.3" => "0.1079", "3.45" => "0.1618" }
}
network_power_per_day.each do |(valid_from, valid_to), values|
  values.each { |kva, value| rules << { kind: "network_power_per_day_#{kva}", value:, valid_from:, valid_to: } }
end

TaxRule.upsert_all(rules, unique_by: [ :kind, :valid_from ])
