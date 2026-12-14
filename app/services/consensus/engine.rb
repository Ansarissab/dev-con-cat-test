# frozen_string_literal: true

module Consensus
  class Engine
    EXCLUDED_STATES = %w[not_enabled not_applicable].freeze

    def initialize(policy)
      config = policy.merged_config
      @weights = config.fetch("weights")
      @hard_stops = config.fetch("hard_stops")
      @hard_stop_warnings = config.fetch("hard_stop_warnings", [])
      @non_blocking_warnings = config.fetch("non_blocking_warnings", [])
      @thresholds = config.fetch("thresholds")
      @fail_modes = config.fetch("fail_modes")
    end

    def call(results)
      entries = results.filter_map { |result| evaluate(result) }
      hard_stops = entries.select { |entry| entry[:hard_stop] }

      weight_total = entries.sum { |entry| entry[:weight] }
      points_total = entries.sum { |entry| entry[:points] }
      score = weight_total.zero? ? 0.0 : (points_total / weight_total * 100).round(2)
      score = 0.0 if hard_stops.any?

      reason_codes = entries.flat_map { |entry| entry[:reason_codes] }.uniq
      reason_codes << "no_applicable_layers" if weight_total.zero?

      Decision.new(
        verdict: decide(entries, hard_stops, weight_total, score),
        score: score,
        reason_codes: reason_codes,
        summary: summarize(hard_stops, score),
        hard_stop: hard_stops.any?,
        layer_scores: entries.map { |entry| layer_score(entry) }
      )
    end

    private

    def evaluate(result)
      state = result.state.to_s
      outcome = result.outcome.to_s
      layer_key = result.layer_key.to_s

      return nil if EXCLUDED_STATES.include?(state) || outcome == "skipped"

      weight = @weights.fetch(layer_key, 0).to_d

      if %w[errored unavailable].include?(state)
        if fail_mode(layer_key) == "open" && !@hard_stops.include?(layer_key)
          return fail_open_entry(layer_key, weight)
        end

        return { layer_key: layer_key, weight: weight, points: 0.to_d, hard_stop: false,
                 warning: true, failed: false, fail_closed: true,
                 reason_codes: [ "fail_closed:#{layer_key}" ] }
      end

      points = points_for(outcome, weight)
      hard_stop = hard_stop?(layer_key, outcome)

      {
        layer_key: layer_key,
        weight: weight,
        points: points,
        hard_stop: hard_stop,
        warning: outcome == "warning",
        failed: %w[failed unknown].include?(outcome),
        fail_closed: false,
        reason_codes: reason_codes_for(layer_key, outcome, hard_stop)
      }
    end

    def fail_open_entry(layer_key, _weight)
      { layer_key: layer_key, weight: 0.to_d, points: 0.to_d, hard_stop: false,
        warning: false, failed: false, fail_closed: false,
        reason_codes: [ "fail_open:#{layer_key}" ] }
    end

    def hard_stop?(layer_key, outcome)
      return false unless @hard_stops.include?(layer_key)
      return true if outcome == "failed"

      outcome == "warning" && @hard_stop_warnings.include?(layer_key)
    end

    def points_for(outcome, weight)
      case outcome
      when "passed" then weight
      when "warning" then weight * 0.5
      else 0.to_d
      end
    end

    def reason_codes_for(layer_key, outcome, hard_stop)
      return [ "hard_stop:#{layer_key}" ] if hard_stop
      return [ "warning:#{layer_key}" ] if outcome == "warning"
      return [ "failed:#{layer_key}" ] if outcome == "failed"
      return [ "unknown:#{layer_key}" ] if outcome == "unknown"

      []
    end

    def fail_mode(layer_key)
      @fail_modes.fetch(layer_key, "closed")
    end

    def decide(entries, hard_stops, weight_total, score)
      return :reject if hard_stops.any?
      return :review if weight_total.zero?
      return :review if entries.any? { |entry| entry[:fail_closed] }

      blocking_signal = entries.any? do |entry|
        entry[:failed] || entry[:fail_closed] ||
          (entry[:warning] && !@non_blocking_warnings.include?(entry[:layer_key]))
      end

      if score >= @thresholds.fetch("accept") && !blocking_signal
        :accept
      elsif score >= @thresholds.fetch("review")
        :review
      else
        :reject
      end
    end

    def layer_score(entry)
      LayerScore.new(
        layer_key: entry[:layer_key],
        weight: entry[:weight],
        points: entry[:points],
        reason_codes: entry[:reason_codes],
        hard_stop: entry[:hard_stop]
      )
    end

    def summarize(hard_stops, score)
      if hard_stops.any?
        "Rejected on a hard stop: #{hard_stops.map { |entry| entry[:layer_key] }.join(', ')}."
      elsif score >= @thresholds.fetch("accept")
        "Consensus score #{score}."
      else
        "Consensus score #{score}, below the accept threshold."
      end
    end
  end
end
