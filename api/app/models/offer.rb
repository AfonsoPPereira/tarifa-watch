# Offers are never deleted. One that leaves the ERSE file keeps its price
# history but has no current prices.
class Offer < ApplicationRecord
  belongs_to :supplier
  has_many :prices, class_name: "OfferPrice"

  # Unlike OfferPrice#valid_to, ends_on is the last day to join.
  scope :available_on, ->(date) {
    where("starts_on IS NULL OR starts_on <= ?", date).where("ends_on IS NULL OR ends_on >= ?", date)
  }
end
