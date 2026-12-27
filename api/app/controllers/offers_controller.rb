# Offers to pick a current contract from. Includes those closed to new customers
# and the indexed ones, since a home may already have them.
class OffersController < ApplicationController
  allow_anonymous

  def index
    offers = Offer.joins(:prices).merge(OfferPrice.current)
      .where(offer_prices: {
        contracted_power_kva: params[:contracted_power_kva].to_s, tariff_type: params[:tariff_type].to_s
      })
      .includes(:supplier).sort_by { |offer| [ offer.supplier.name, offer.name, offer.external_code ] }

    render json: offers.map { |offer|
      { code: offer.external_code, name: offer.name, supplier: offer.supplier.name, indexed: offer.indexed }
    }
  end
end
