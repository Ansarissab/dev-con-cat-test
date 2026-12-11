# frozen_string_literal: true

module Consensus
  Decision = Data.define(:verdict, :score, :reason_codes, :summary, :hard_stop) do
    def accepted? = verdict == :accepted
    def review? = verdict == :review
    def rejected? = verdict == :rejected
  end
end
