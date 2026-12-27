module Tariffs
  # Estimated yearly bill of a household in mainland Portugal, VAT included.
  # Assumes that consumption is spread evenly over the year. Large families and
  # the social tariff are not covered.
  #
  # Matches the ERSE simulator, which leaves out the DGEG fee (about 1 euro a
  # year, the same for every offer). One known difference: the simulator seems to
  # count discount_per_kwh twice, and this class counts it once.
  class YearlyCost
    DAYS = 365
    MONTHS = 12

    # `taxes` is excise and media contribution. Every part includes its VAT and is
    # rounded to the cent. discounts is positive and lowers the total.
    Result = Data.define(:energy, :power, :taxes, :mandatory_services, :discounts) do
      def total = energy + power + taxes + mandatory_services - discounts
    end

    def self.call(profile:, price:, rules:) = new(profile:, price:, rules:).call

    def initialize(profile:, price:, rules:)
      unless profile.yearly_kwh.keys.sort == price.energy_per_kwh.keys.sort
        raise ArgumentError, "consumption periods #{profile.yearly_kwh.keys} do not match prices #{price.energy_per_kwh.keys}"
      end

      @profile = profile
      @price = price
      @rules = rules
      @total_kwh = profile.yearly_kwh.values.sum
    end

    def call
      Result.new(
        energy: energy.round(2),
        power: power.round(2),
        taxes: (excise + media).round(2),
        mandatory_services: @price.mandatory_services_per_year.to_d.round(2),
        discounts: discounts.round(2)
      )
    end

    private

    def energy
      with_energy_vat(net_energy)
    end

    def net_energy
      @profile.yearly_kwh.sum { |period, kwh| kwh * @price.energy_per_kwh.fetch(period) }
    end

    def with_energy_vat(amount)
      reduced(amount * reduced_share) + standard(amount * (1 - reduced_share))
    end

    # The kWh with reduced VAT are split between periods in proportion to their
    # consumption, so the same share applies to all of them.
    def reduced_share
      return 0 if @total_kwh.zero? || @profile.contracted_power_kva > @rules.reduced_vat_max_kva

      [ @rules.reduced_vat_kwh_per_30_days * DAYS / 30 / @total_kwh, 1 ].min
    end

    # Reduced VAT covers the network access part of the power price, and only for
    # the contracted powers listed in the rules. Offers may charge less than that.
    def power
      per_day = @price.power_per_day
      network = [ @rules.network_power_per_day.fetch(@profile.contracted_power_kva.to_d, 0), per_day ].min
      reduced(network * DAYS) + standard((per_day - network) * DAYS)
    end

    def excise = standard(@total_kwh * @rules.excise_per_kwh)

    def media
      return 0 if @total_kwh < @rules.media_min_yearly_kwh

      reduced(@rules.media_per_month * MONTHS)
    end

    # The simulator applies standard VAT to the whole power discount.
    def discounts
      @price.discount_per_year +
        standard(@price.power_per_day * DAYS * @price.power_discount) +
        with_energy_vat(net_energy * @price.energy_discount + @total_kwh * @price.discount_per_kwh)
    end

    def reduced(amount) = amount * (1 + @rules.vat_reduced)
    def standard(amount) = amount * (1 + @rules.vat_standard)
  end
end
