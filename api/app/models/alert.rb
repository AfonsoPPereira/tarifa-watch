# An email that was sent.
class Alert < ApplicationRecord
  belongs_to :home
  belongs_to :offer
end
