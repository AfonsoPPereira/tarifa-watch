class User < ApplicationRecord
  has_secure_password

  has_many :sessions, dependent: :delete_all
  has_many :homes, dependent: :destroy

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :email, presence: true, uniqueness: true, length: { maximum: 255 }, format: { with: /\A[^@\s]+@[^@\s]+\.[^@\s]+\z/ }
  validates :password, length: { minimum: 12 }, allow_nil: true
end
