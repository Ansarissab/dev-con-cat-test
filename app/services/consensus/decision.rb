# frozen_string_literal: true

module Consensus
  Decision = Data.define(:verdict, :score, :reason_codes, :summary, :hard_stop, :layer_scores) do
    def accepted? = verdict == :accept
    def review? = verdict == :review
    def rejected? = verdict == :reject
  end
end
