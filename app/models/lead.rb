# frozen_string_literal: true

class Lead < ApplicationRecord
  include PubliclyIdentifiable

  public_id_prefix "L-"

  acts_as_tenant :account

  STATUSES = { received: 0, verifying: 1, completed: 2, failed: 3, on_hold: 4 }.freeze

  enum :status, STATUSES

  belongs_to :account
  belongs_to :pixel
  belongs_to :visit, optional: true

  has_many :verifications, dependent: :destroy
  has_many :activities, dependent: :destroy
  has_many :credit_transactions, dependent: :nullify
  has_many :consent_certificates, dependent: :destroy

  include NormalizesPhone

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :first_name, :last_name, :email, :phone, :landing_page_url,
            :captured_at, :submitted_at, presence: true
  validates :email, format: { with: /\A[^@\s]+@[^@\s]+\z/ }, allow_blank: true
  validates :phone, format: { with: /\A\+?[0-9]{7,15}\z/ }, allow_blank: true
  validates :form_dwell_ms, numericality: { greater_than_or_equal_to: 0, only_integer: true }
  validates :external_id, uniqueness: true, allow_nil: true

  scope :recent, -> { order(created_at: :desc) }

  def latest_verification
    return verifications.max_by(&:created_at) if verifications.loaded?

    verifications.order(created_at: :desc).first
  end
end
