module Tariffs
  # The taxes and regulated values that apply on one date.
  #
  # network_power_per_day: regulated network access price by contracted power.
  # Only the powers with reduced VAT on that term are needed.
  Rules = Data.define(
    :vat_standard, :vat_reduced, :reduced_vat_kwh_per_30_days, :reduced_vat_max_kva,
    :excise_per_kwh, :media_per_month, :media_min_yearly_kwh, :network_power_per_day
  ) do
    # Raises KeyError when a value is missing: a tax counted as zero would go unnoticed.
    def self.on(date)
      values = TaxRule.valid_on(date).pluck(:kind, :value).to_h
      network, single = values.partition { |kind, _| kind.start_with?("network_power_per_day_") }.map(&:to_h)
      raise KeyError, "no network access prices on #{date}" if network.empty?

      new(
        **(members - [ :network_power_per_day ]).to_h { |name| [ name, single.fetch(name.to_s) ] },
        network_power_per_day: network.transform_keys { |kind| BigDecimal(kind.delete_prefix("network_power_per_day_")) }
      )
    end
  end
end
