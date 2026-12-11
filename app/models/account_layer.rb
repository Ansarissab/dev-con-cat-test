# frozen_string_literal: true

class AccountLayer < ApplicationRecord
  acts_as_tenant :account

  belongs_to :account
  belongs_to :layer

  validates :layer_id, uniqueness: { scope: :account_id }

  scope :enabled, -> { where(enabled: true) }
end
