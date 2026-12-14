# frozen_string_literal: true

module Verifications
  class CostCalculator
    def initialize(account)
      @account = account
    end

    def estimated
      cost = @account.account_layers.enabled.includes(:layer).sum { |entry| entry.layer.credit_cost }
      [ cost, 1 ].max
    end

    def actual(outcomes)
      layers = Layer.where(key: outcomes.keys).index_by(&:key)
      cost = outcomes.sum do |layer_key, outcome|
        next 0 unless %i[succeeded errored].include?(outcome.state)

        layers.fetch(layer_key, nil)&.credit_cost.to_i
      end

      [ cost, 1 ].max
    end
  end
end
