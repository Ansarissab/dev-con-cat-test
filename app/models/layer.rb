# frozen_string_literal: true

class Layer < ApplicationRecord
  has_many :account_layers, dependent: :destroy
  has_many :accounts, through: :account_layers
  has_many :layer_results, dependent: :nullify

  validates :key, presence: true, uniqueness: true
  validates :name, presence: true
  validates :credit_cost, numericality: { greater_than_or_equal_to: 0, only_integer: true }

  scope :active, -> { where(active: true) }
end
