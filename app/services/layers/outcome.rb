# frozen_string_literal: true

module Layers
  Outcome = Data.define(:state, :outcome, :detail, :raw_payload) do
    def self.passed(detail, raw_payload = {})
      new(state: :succeeded, outcome: :passed, detail: detail, raw_payload: raw_payload)
    end

    def self.warning(detail, raw_payload = {})
      new(state: :succeeded, outcome: :warning, detail: detail, raw_payload: raw_payload)
    end

    def self.failed(detail, raw_payload = {})
      new(state: :succeeded, outcome: :failed, detail: detail, raw_payload: raw_payload)
    end

    def self.not_applicable(detail = nil, raw_payload = {})
      new(state: :not_applicable, outcome: :skipped, detail: detail, raw_payload: raw_payload)
    end

    def self.unavailable(detail, raw_payload = {})
      new(state: :unavailable, outcome: :unknown, detail: detail, raw_payload: raw_payload)
    end
  end
end
