class AlertsController < ApplicationController
  LIMIT = 20

  def index
    home = current_user.homes.find(params[:home_id])
    alerts = home.alerts.includes(offer: :supplier).order(sent_at: :desc).limit(LIMIT)

    render json: alerts.map { |alert|
      {
        **alert.slice(:id, :sent_at, :yearly_saving),
        offer: { code: alert.offer.external_code, name: alert.offer.name, supplier: alert.offer.supplier.name }
      }
    }
  end
end
