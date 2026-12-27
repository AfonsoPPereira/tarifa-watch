class AlertMailer < ApplicationMailer
  helper_method :euros

  def saving(alert:, entry:, current_cost:)
    @alert = alert
    @entry = entry
    @offer = entry.offer
    @current_cost = current_cost
    @data_date = ImportRun.data_date

    mail to: alert.home.user.email, subject: "Pode poupar #{euros(alert.yearly_saving)} por ano em eletricidade"
  end

  private

  def euros(amount)
    ActiveSupport::NumberHelper.number_to_currency(amount, unit: "€", format: "%n %u", separator: ",", delimiter: " ")
  end
end
