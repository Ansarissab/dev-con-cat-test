# frozen_string_literal: true

class ConsentCertificate < ApplicationRecord
  acts_as_tenant :account

  STATUSES = { issued: 0, revoked: 1 }.freeze

  enum :status, STATUSES

  belongs_to :account
  belongs_to :lead
  belongs_to :verification

  validates :serial_number, :digest, presence: true, uniqueness: true

  before_update :prevent_update

  scope :issued, -> { where(status: :issued) }

  def self.digest_for(payload)
    Digest::SHA256.hexdigest(JSON.generate(canonicalize(payload)))
  end

  def self.canonicalize(value)
    case value
    when Hash
      value.keys.sort.each_with_object({}) do |key, memo|
        memo[key] = canonicalize(value[key])
      end
    when Array
      value.map { |entry| canonicalize(entry) }
    else
      value
    end
  end
  private_class_method :canonicalize

  def verified?
    digest == self.class.digest_for(payload)
  end

  private

  def prevent_update
    raise ActiveRecord::ReadOnlyRecord, "Consent certificates are immutable"
  end
end
