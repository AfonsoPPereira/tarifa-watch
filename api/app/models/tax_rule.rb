# One tax, fee or regulated value during [valid_from, valid_to). A change by law
# adds a row, so a cost can be calculated for any date.
class TaxRule < ApplicationRecord
  scope :valid_on, ->(date) { where(valid_from: ..date).where("valid_to IS NULL OR valid_to > ?", date) }
end
