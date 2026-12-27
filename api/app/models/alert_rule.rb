class AlertRule < ApplicationRecord
  belongs_to :home

  scope :active, -> { where(active: true) }

  validates :min_yearly_saving, numericality: { greater_than: 0, less_than_or_equal_to: 5000 }
  validates :active, inclusion: [ true, false ]
end
