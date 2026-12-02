class Session < ApplicationRecord
  DEFAULT_TTL = 24.hours

  belongs_to :user

  has_secure_token :token

  before_validation :set_default_expiration, on: :create

  validates :expires_at, presence: true

  scope :active, -> { where("expires_at > ?", Time.current) }

  private

  def set_default_expiration
    self.expires_at ||= DEFAULT_TTL.from_now
  end
end
