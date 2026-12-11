# frozen_string_literal: true

module PubliclyIdentifiable
  extend ActiveSupport::Concern

  ID_PREFIX = 6

  included do
    before_validation :assign_public_id, on: :create
    validates :public_id, presence: true, uniqueness: true
  end

  class_methods do
    def public_id_prefix(prefix = nil)
      @public_id_prefix = prefix if prefix
      @public_id_prefix
    end
  end

  private

  def assign_public_id
    return if public_id.present?

    self.public_id = "#{self.class.public_id_prefix}#{SecureRandom.hex(ID_PREFIX)}"
  end
end
