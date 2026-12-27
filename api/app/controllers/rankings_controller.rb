# The ranking of a saved home, or of one described in the request, which needs no
# account. Amounts are JSON strings, so that clients do not read them as floats.
class RankingsController < ApplicationController
  allow_anonymous unless: -> { params.key?(:home_id) }

  def show
    saved_home = current_user.homes.find(params[:home_id]) if params.key?(:home_id)
    home = saved_home || HomeProfile.new(params.permit(*HomeDetails::ATTRIBUTES))
    return render_errors(home) if home.invalid?

    data_date = ImportRun.data_date
    return render json: { error: "no offers imported yet" }, status: :service_unavailable unless data_date

    entries = Tariffs::Ranking.call(
      contracted_power_kva: home.contracted_power_kva, yearly_kwh: home.consumption, date: Date.current
    )
    current_cost = saved_home&.contract&.yearly_cost(date: Date.current)
    render json: {
      data_date:,
      current_cost: current_cost && cost_json(current_cost),
      offers: entries.map { |entry| offer_json(entry, current_cost) }
    }
  end

  private

  def offer_json(entry, current_cost)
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
      yearly_cost: cost_json(entry.cost),
      yearly_saving: current_cost && current_cost.total - entry.cost.total
    }
  end

  def cost_json(cost) = { total: cost.total, **cost.to_h }
end
