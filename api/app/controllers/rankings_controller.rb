# Amounts are JSON strings, so that clients do not read them as floats.
class RankingsController < ApplicationController
  def show
    home = HomeProfile.new(home_params)
    return render json: { errors: home.errors }, status: :unprocessable_content if home.invalid?

    data_date = ImportRun.data_date
    return render json: { error: "no offers imported yet" }, status: :service_unavailable unless data_date

    entries = Tariffs::Ranking.call(
      contracted_power_kva: home.contracted_power_kva, yearly_kwh: home.consumption, date: Date.current
    )
    render json: { data_date:, offers: entries.map { |entry| offer_json(entry) } }
  end

  private

  def home_params
    params.permit(*HomeProfile.attribute_names)
  end

  def offer_json(entry)
    offer = entry.offer
    {
      code: offer.external_code,
      name: offer.name,
      supplier: offer.supplier.name,
      tariff_type: entry.tariff_type,
      ends_on: offer.ends_on,
      new_customer_discount: offer.new_customer_discount,
      restricted: offer.restricted,
      restrictions: offer.restrictions,
      yearly_cost: { total: entry.cost.total, **entry.cost.to_h }
    }
  end
end
