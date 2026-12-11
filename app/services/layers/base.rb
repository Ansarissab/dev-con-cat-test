# frozen_string_literal: true

module Layers
  class Base
    def initialize(lead:, payload:)
      @lead = lead
      @payload = payload || {}
    end

    def call
      return Outcome.not_applicable("No provider data for this lead.") if payload.empty?

      evaluate
    end

    private

    attr_reader :lead, :payload

    def evaluate
      raise NotImplementedError
    end
  end
end
