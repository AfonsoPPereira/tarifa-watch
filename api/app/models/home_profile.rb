# The home described in a ranking request. Not stored.
class HomeProfile
  include ActiveModel::Model
  include ActiveModel::Attributes

  attribute :contracted_power_kva, :decimal
  attribute :tariff_type, :string
  # Kept as text until validated: a decimal attribute would turn "abc" into 0.
  attribute :yearly_kwh, :string
  attribute :yearly_kwh_peak, :string
  attribute :yearly_kwh_off_peak, :string

  include HomeDetails
end
