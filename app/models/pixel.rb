# frozen_string_literal: true

class Pixel < ApplicationRecord
  include PubliclyIdentifiable

  public_id_prefix "px_"

  acts_as_tenant :account

  belongs_to :account
  has_many :visits, dependent: :destroy
  has_many :leads, dependent: :destroy
  has_many :pixel_layers, dependent: :destroy
  has_many :layers, through: :pixel_layers

  validates :name, presence: true
  validates :allowed_domains, presence: true

  validate :allowed_domains_must_be_hosts

  scope :active, -> { where(active: true) }

  def allowed_domains_text
    allowed_domains.join(", ")
  end

  def allowed_domains_text=(value)
    self.allowed_domains = value.to_s.split(",").map { |domain| domain.strip.downcase }.reject(&:blank?)
  end

  def snippet(endpoint:)
    base = endpoint.to_s.chomp("/")
    %(<script async src="#{base}/super-pixel.js" data-pixel-id="#{public_id}" data-endpoint="#{base}/pixel"></script>)
  end

  def enabled_layer_keys
    return account.enabled_layer_keys if pixel_layers.empty?

    pixel_layers.enabled.includes(:layer).map { |entry| entry.layer.key }
  end

  private

  def allowed_domains_must_be_hosts
    allowed_domains.each do |domain|
      next if domain.match?(/\A[a-z0-9]([a-z0-9.-]*[a-z0-9])?\z/)

      errors.add(:allowed_domains, "contains an invalid host: #{domain}")
    end
  end
end
