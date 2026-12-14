class User < ApplicationRecord
  ROLES = %w[customer admin].freeze
  LOCALES = %w[en fr de es].freeze

  has_secure_password
  has_many :bookings, dependent: :restrict_with_error

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP },
                    uniqueness: { case_sensitive: false }
  validates :full_name, presence: true
  validates :password, length: { minimum: 8 }, allow_nil: true
  validates :role, inclusion: { in: ROLES }
  validates :locale, inclusion: { in: LOCALES }

  def admin? = role == "admin"
end
