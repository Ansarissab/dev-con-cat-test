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
    Digest::SHA256.hexdigest(JSON.generate(payload))
  end

  def verified?
    digest == self.class.digest_for(payload)
  end

  private

  def prevent_update
    raise ActiveRecord::ReadOnlyRecord, "Consent certificates are immutable"
  end
end
