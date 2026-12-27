# The home described in a ranking request. Not stored.
class HomeProfile
  include ActiveModel::Model
  include ActiveModel::Attributes

  # Contracted powers of homes in mainland Portugal, in kVA.
  POWERS = %w[1.15 2.3 3.45 4.6 5.75 6.9 10.35 13.8 17.25 20.7].map(&:to_d).freeze
  MAX_YEARLY_KWH = 100_000
  CONSUMPTION = {
    "flat" => { flat: :yearly_kwh },
    "two_period" => { peak: :yearly_kwh_peak, off_peak: :yearly_kwh_off_peak }
  }.freeze

  attribute :contracted_power_kva, :decimal
  attribute :tariff_type, :string
  # Kept as text until validated: a decimal attribute would turn "abc" into 0.
  attribute :yearly_kwh, :string
  attribute :yearly_kwh_peak, :string
  attribute :yearly_kwh_off_peak, :string

  validates :contracted_power_kva, inclusion: { in: POWERS }
  validates :tariff_type, inclusion: { in: CONSUMPTION.keys }
  with_options numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: MAX_YEARLY_KWH } do
    validates :yearly_kwh, if: -> { tariff_type == "flat" }
    validates :yearly_kwh_peak, :yearly_kwh_off_peak, if: -> { tariff_type == "two_period" }
  end

  def consumption
    CONSUMPTION.fetch(tariff_type).transform_values { |attribute| public_send(attribute).to_d }
  end
end
