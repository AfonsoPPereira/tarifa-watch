# Prices are never overwritten: a change closes the current row and adds another.
# The period is [valid_from, valid_to), so a price replaced on the day it was
# imported has an empty period.
class OfferPrice < ApplicationRecord
  belongs_to :offer

  enum :tariff_type, { flat: "flat", two_period: "two_period", three_period: "three_period" }, suffix: :tariff

  scope :current, -> { where(valid_to: nil) }
end
