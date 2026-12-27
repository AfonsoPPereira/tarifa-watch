class HomesController < ApplicationController
  def index
    render json: current_user.homes.includes(:alert_rule, contract: { offer: :supplier }).order(:id).map { |home| home_json(home) }
  end

  def create
    save(current_user.homes.new, status: :created)
  end

  def update
    save(current_user.homes.find(params[:id]), status: :ok)
  end

  private

  def save(home, status:)
    if home.update(params.permit(*HomeDetails::ATTRIBUTES))
      render json: home_json(home), status:
    else
      render_errors(home)
    end
  end

  def home_json(home)
    {
      id: home.id,
      **home.slice(*HomeDetails::ATTRIBUTES),
      contract: home.contract && contract_json(home.contract),
      alert_rule: home.alert_rule&.slice(:min_yearly_saving, :active)
    }
  end

  def contract_json(contract)
    offer = contract.offer
    {
      **contract.slice(:power_per_day, *Contract::ENERGY_COLUMNS, :mandatory_services_per_year),
      offer: offer && { code: offer.external_code, name: offer.name, supplier: offer.supplier.name }
    }
  end
end
