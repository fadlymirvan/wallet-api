class User < ApplicationRecord
  include Walletable

  has_secure_password

  has_many :sessions, dependent: :destroy
  has_many :stock_holdings, dependent: :destroy

  normalizes :email, with: -> (email) { email.strip.downcase }

  validates :name, presence: true
  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 8 }, if: -> { new_record? || password.present? }

end
