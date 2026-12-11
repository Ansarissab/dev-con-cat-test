# frozen_string_literal: true

class User < ApplicationRecord
  include PubliclyIdentifiable

  public_id_prefix "u_"

  ROLES = %w[super_admin account_admin member].freeze

  devise :database_authenticatable, :registerable, :confirmable,
         :recoverable, :rememberable, :validatable

  enum :role, ROLES.each_with_index.to_h { |role, index| [ role.to_sym, index ] },
       default: :member

  belongs_to :account, optional: true

  validates :name, presence: true
  validates :account, presence: true, unless: :super_admin?
end
