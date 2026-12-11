# frozen_string_literal: true

class CrmRecord < ApplicationRecord
  include PubliclyIdentifiable

  public_id_prefix "crm_"

  acts_as_tenant :account

  belongs_to :account

  include NormalizesPhone

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :external_id, presence: true, uniqueness: { scope: :account_id }
  validates :email, :phone, presence: true

  scope :matching_phone, ->(phone) { where(phone: phone) }
  scope :matching_email, ->(email) { where(email: email) }
end
