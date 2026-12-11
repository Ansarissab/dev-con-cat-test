# frozen_string_literal: true

class Pixel < ApplicationRecord
  acts_as_tenant :account

  belongs_to :account
  has_many :visits, dependent: :destroy
  has_many :leads, dependent: :destroy

  validates :public_id, presence: true, uniqueness: true
  validates :name, presence: true

  before_validation :assign_public_id, on: :create

  scope :active, -> { where(active: true) }

  private

  def assign_public_id
    self.public_id ||= "px_#{SecureRandom.hex(3)}"
  end
end
