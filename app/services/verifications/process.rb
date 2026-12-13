# frozen_string_literal: true

module Verifications
  class Process
    def initialize(lead, policy: nil)
      @lead = lead
      @account = lead.account
      @policy = policy || default_policy
    end

    def call
      verification = nil
      settled = false

      verification = @account.verifications.create!(
        lead: @lead,
        consensus_policy: @policy,
        status: :pending,
        policy_snapshot: @policy.merged_config
      )
      @lead.update!(status: :verifying)
      record_activity(verification, "verification_started", "Verification started")

      return place_on_hold(verification, "account_canceled", "On hold: the account is canceled.") if @account.canceled?

      estimate = estimated_cost
      charge(verification, estimate)
      return verification if verification.reload.on_hold?

      verification.update!(status: :running, started_at: Time.current)
      outcomes = Layers::MockRunner.new(@lead).call
      persist_results(verification, outcomes)

      decision = Consensus::Engine.new(@policy).call(verification.layer_results.reload)
      apply_decision(verification, decision)
      sync_crm_record(verification)

      actual = actual_cost(outcomes)
      settle(verification, estimate, actual)
      settled = true
      Certificates::Issue.new(verification.reload).call
      record_activity(verification, "certificate_issued", "Consent certificate issued",
                      initiator: "system", result: "success")
      @lead.update!(status: :completed)

      verification.reload
    rescue StandardError => error
      fail_run(verification, error) unless settled
      raise
    end

    private

    def default_policy
      @account.consensus_policies.active.first ||
        @account.consensus_policies.create!(name: "Default", config: {})
    end

    def estimated_cost
      cost = @account.account_layers.enabled.includes(:layer).sum { |entry| entry.layer.credit_cost }
      [ cost, 1 ].max
    end

    def actual_cost(outcomes)
      layers = Layer.where(key: outcomes.keys).index_by(&:key)
      cost = outcomes.sum do |layer_key, outcome|
        next 0 unless %i[succeeded errored].include?(outcome.state)

        layers.fetch(layer_key, nil)&.credit_cost.to_i
      end

      [ cost, 1 ].max
    end

    def charge(verification, amount)
      Credits::Charge.new.call(account: @account, verification: verification, amount: amount)
    rescue Credits::InsufficientCredits
      place_on_hold(verification, "insufficient_credits",
                    "On hold: the account does not have enough credits.")
    end

    def place_on_hold(verification, reason, summary)
      verification.update!(
        status: :on_hold,
        verdict: :review,
        reason_codes: [ reason ],
        summary: summary,
        completed_at: Time.current
      )
      @lead.update!(status: :on_hold)
      record_activity(verification, "verification_blocked", summary,
                      initiator: "credits", result: "on_hold")
      verification
    end

    def persist_results(verification, outcomes)
      layers = Layer.where(key: outcomes.keys).index_by(&:key)

      outcomes.each do |layer_key, outcome|
        verification.layer_results.create!(
          layer: layers[layer_key],
          layer_key: layer_key,
          state: outcome.state,
          outcome: outcome.outcome,
          detail: outcome.detail,
          raw_payload: outcome.raw_payload
        )
        record_activity(
          verification,
          "layer_result",
          "#{layer_key}: #{outcome.outcome}",
          payload: { layer_key: layer_key, state: outcome.state.to_s,
                     outcome: outcome.outcome.to_s, detail: outcome.detail },
          initiator: "layer:#{layer_key}",
          result: outcome.outcome.to_s
        )
      end
    end

    def apply_decision(verification, decision)
      decision.layer_scores.each do |score|
        verification.layer_results.find_by(layer_key: score.layer_key)&.update!(
          weight: score.weight,
          points: score.points
        )
      end

      verification.update!(
        status: :completed,
        verdict: decision.verdict,
        score: decision.score,
        reason_codes: decision.reason_codes,
        summary: decision.summary,
        completed_at: Time.current
      )
      record_activity(verification, "verdict", decision.summary,
                      payload: { verdict: decision.verdict.to_s, score: decision.score.to_s,
                                 reason_codes: decision.reason_codes },
                      initiator: "consensus", result: decision.verdict.to_s)
    end

    def sync_crm_record(verification)
      return unless verification.accept?

      CrmRecord.find_or_create_by!(account: @account, external_id: @lead.public_id) do |record|
        record.first_name = @lead.first_name
        record.last_name = @lead.last_name
        record.email = @lead.email
        record.phone = @lead.phone
        record.recorded_at = @lead.submitted_at
      end
    end

    def settle(verification, estimate, actual)
      actual = 0 if verification.reason_codes.include?("hard_stop:duplicate_detection")

      Credits::Refund.new.call(account: @account, verification: verification,
                               amount: estimate - actual)
      verification.update!(credits_charged: actual)
    end

    def fail_run(verification, error)
      return unless verification

      refund_remaining_charge(verification)
      verification.update_columns(status: Verification.statuses[:failed],
                                  summary: "Failed: #{error.class}",
                                  completed_at: Time.current)
      @lead.update_columns(status: Lead.statuses[:failed])
      record_activity(verification, "verdict", "Verification failed: #{error.class}",
                      initiator: "system", result: "failed")
    rescue StandardError => cleanup_error
      Rails.logger.error("Verification cleanup failed: #{cleanup_error.message}")
    end

    def refund_remaining_charge(verification)
      charged = verification.credit_transactions.charge.sum(:amount).to_i.abs
      refunded = verification.credit_transactions.refund.sum(:amount).to_i
      remaining = charged - refunded
      return unless remaining.positive?

      Credits::Refund.new.call(account: @account, verification: verification, amount: remaining)
    end

    def record_activity(verification, kind, message, payload: {}, initiator: "system", result: "info")
      Activity.record!(
        account: @account,
        lead: @lead,
        verification: verification,
        kind: kind,
        message: message,
        payload: payload,
        initiator: initiator,
        result: result
      )
    end
  end
end
