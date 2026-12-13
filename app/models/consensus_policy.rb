# frozen_string_literal: true

class ConsensusPolicy < ApplicationRecord
  acts_as_tenant :account

  DEFAULT_CONFIG = {
    "hard_stops" => %w[blacklist_alliance dnc trustedform duplicate_detection anura voice],
    "hard_stop_warnings" => [],
    "non_blocking_warnings" => %w[duplicate_detection],
    "weights" => {
      "vpn_proxy" => 10,
      "anura" => 15,
      "trustedform" => 20,
      "blacklist_alliance" => 20,
      "dnc" => 20,
      "phone_validation" => 10,
      "email_validation" => 10,
      "enrichment" => 5,
      "duplicate_detection" => 15,
      "voice" => 10
    },
    "thresholds" => { "accept" => 80, "review" => 40 },
    "fail_modes" => {
      "trustedform" => "closed",
      "dnc" => "closed",
      "blacklist_alliance" => "closed",
      "phone_validation" => "closed",
      "email_validation" => "closed",
      "duplicate_detection" => "closed",
      "enrichment" => "open",
      "voice" => "open"
    }
  }.freeze

  belongs_to :account

  validates :name, presence: true, uniqueness: { scope: :account_id }
  validate :config_must_be_a_hash

  scope :active, -> { where(active: true) }

  def setting(key)
    config.fetch(key, DEFAULT_CONFIG[key])
  end

  def merged_config
    DEFAULT_CONFIG.deep_merge(config)
  end

  private

  def config_must_be_a_hash
    return errors.add(:config, "must be a hash") unless config.is_a?(Hash)

    weights = config["weights"]
    if weights && (!weights.is_a?(Hash) || weights.values.any? { |value| !value.is_a?(Numeric) || value.negative? })
      errors.add(:config, "weights must be non-negative numbers")
    end

    thresholds = config["thresholds"]
    if thresholds && (!thresholds.is_a?(Hash) ||
                      !thresholds["accept"].is_a?(Numeric) ||
                      !thresholds["review"].is_a?(Numeric) ||
                      thresholds["accept"] < thresholds["review"])
      errors.add(:config, "thresholds must include accept and review, with accept >= review")
    end

    fail_modes = config["fail_modes"]
    if fail_modes && (!fail_modes.is_a?(Hash) || fail_modes.values.any? { |value| !%w[open closed].include?(value) })
      errors.add(:config, "fail modes must be open or closed")
    end

    %w[hard_stops hard_stop_warnings non_blocking_warnings].each do |key|
      errors.add(:config, "#{key} must be an array") if config[key] && !config[key].is_a?(Array)
    end
  end
end
