# frozen_string_literal: true

module Consensus
  LayerScore = Data.define(:layer_key, :weight, :points, :reason_codes, :hard_stop)
end
