# Takes an offer_code, or the prices of a contract that is not on the list.
class ContractsController < ApplicationController
  before_action { @home = current_user.homes.find(params[:home_id]) }

  def update
    contract = params[:offer_code].present? ? from_offer : Contract.new(home: @home, **typed_prices)
    return render json: { errors: { offer_code: [ "has no price for this home" ] } }, status: :unprocessable_content unless contract
    return render_errors(contract) if contract.invalid?

    # Locks the home, so that two requests cannot both insert a contract.
    @home.with_lock do
      Contract.where(home: @home).delete_all
      contract.save!
    end
    head :no_content
  end

  def destroy
    Contract.where(home: @home).delete_all
    head :no_content
  end

  private

  def from_offer
    offer = Offer.find_by(external_code: params[:offer_code].to_s)
    Contract.from_offer(offer, home: @home) if offer
  end

  def typed_prices
    params.permit(:power_per_day, *Contract::ENERGY_COLUMNS, :mandatory_services_per_year).to_h.symbolize_keys
  end
end
