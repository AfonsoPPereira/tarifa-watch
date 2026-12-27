# Emails the owner of a home when another offer saves at least the amount they
# chose, unless they already know about it.
class SavingsAlert
  # How much more an offer must save before it is announced again.
  REPEAT_AFTER_GROWTH = 10

  def self.call(home) = new(home).call

  def initialize(home)
    @home = home
  end

  # The lock stops two runs from sending the same alert. The email goes last, so
  # that a failed delivery also undoes the record and a retry sends it.
  def call
    @home.with_lock do
      next unless @home.contract && @home.alert_rule&.active?

      current_cost = @home.contract.yearly_cost(date: Date.current)
      entry = best_entry
      next unless entry

      saving = current_cost.total - entry.cost.total
      next if saving < @home.alert_rule.min_yearly_saving || known?(entry.offer, saving)

      alert = @home.alerts.create!(offer: entry.offer, yearly_saving: saving, sent_at: Time.current)
      AlertMailer.saving(alert:, entry:, current_cost:).deliver_now
      alert
    end
  end

  private

  def best_entry
    Tariffs::Ranking
      .call(contracted_power_kva: @home.contracted_power_kva, yearly_kwh: @home.consumption, date: Date.current)
      .find { |entry| entry.offer.id != @home.contract.offer_id }
  end

  # Compares with the last alert for the same offer, not the last alert: two
  # offers that take turns as the cheapest are announced once each. Alerts from
  # before the current contract compared with other prices.
  def known?(offer, saving)
    last = @home.alerts.where(offer:, sent_at: @home.contract.created_at..).order(:sent_at).last
    last.present? && saving < last.yearly_saving + REPEAT_AFTER_GROWTH
  end
end
