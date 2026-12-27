class Home < ApplicationRecord
  include HomeDetails

  belongs_to :user
  has_one :contract, dependent: :destroy
  has_one :alert_rule, dependent: :destroy
  has_many :alerts, dependent: :delete_all

  # Without a contract there is nothing to compare offers with.
  scope :with_alerts, -> { joins(:contract, :alert_rule).merge(AlertRule.active) }

  before_validation :clear_unused_consumption
  # The contract's prices are for one power and one tariff type.
  after_update :remove_contract, if: -> { saved_change_to_contracted_power_kva? || saved_change_to_tariff_type? }

  private

  def clear_unused_consumption
    return unless CONSUMPTION.key?(tariff_type)

    (CONSUMPTION.values.flat_map(&:values) - CONSUMPTION[tariff_type].values).each { |name| self[name] = nil }
  end

  def remove_contract
    contract&.destroy!
    reset_contract
  end
end
