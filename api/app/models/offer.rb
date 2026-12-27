# Offers are never deleted. One that leaves the ERSE file keeps its price
# history but has no current prices.
class Offer < ApplicationRecord
  belongs_to :supplier
  has_many :prices, class_name: "OfferPrice"
end
