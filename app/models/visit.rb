# frozen_string_literal: true

class Visit < ApplicationRecord
  acts_as_tenant :account

  belongs_to :account
  belongs_to :pixel
  has_many :leads, dependent: :nullify

  validates :session_id, presence: true, uniqueness: true
  validates :started_at, presence: true

  scope :recent, -> { order(started_at: :desc) }
end
