# frozen_string_literal: true

module ApplicationHelper
  VERDICT_TONES = {
    "accept" => "border-emerald-800 bg-emerald-950 text-emerald-300",
    "review" => "border-amber-800 bg-amber-950 text-amber-300",
    "reject" => "border-rose-800 bg-rose-950 text-rose-300",
    "unrated" => "border-slate-700 bg-slate-900 text-slate-400"
  }.freeze

  LEAD_STATUS_TONES = {
    "received" => "border-sky-800 bg-sky-950 text-sky-300",
    "verifying" => "border-amber-800 bg-amber-950 text-amber-300",
    "completed" => "border-slate-700 bg-slate-900 text-slate-400",
    "failed" => "border-rose-800 bg-rose-950 text-rose-300",
    "on_hold" => "border-orange-800 bg-orange-950 text-orange-300"
  }.freeze

  VERDICT_BANNERS = {
    "accept" => "border-emerald-800 bg-emerald-950",
    "review" => "border-amber-800 bg-amber-950",
    "reject" => "border-rose-800 bg-rose-950",
    "unrated" => "border-slate-800 bg-slate-900"
  }.freeze

  def verdict_banner_classes(verdict)
    VERDICT_BANNERS.fetch(verdict.to_s, VERDICT_BANNERS["unrated"])
  end

  OUTCOME_TONES = {
    "passed" => "border-emerald-800 bg-emerald-950 text-emerald-300",
    "warning" => "border-amber-800 bg-amber-950 text-amber-300",
    "failed" => "border-rose-800 bg-rose-950 text-rose-300",
    "skipped" => "border-slate-700 bg-slate-900 text-slate-400",
    "unknown" => "border-slate-700 bg-slate-900 text-slate-400"
  }.freeze

  def back_link(text, path)
    link_to path, class: "inline-flex items-center gap-2 text-sm text-slate-400 hover:text-slate-200" do
      safe_join([
        tag.svg(xmlns: "http://www.w3.org/2000/svg", viewBox: "0 0 20 20",
                fill: "currentColor", class: "h-4 w-4") do
          tag.path("fill-rule" => "evenodd", "clip-rule" => "evenodd",
                   d: "M17 10a.75.75 0 0 1-.75.75H5.612l4.158 3.96a.75.75 0 1 1-1.04 1.08l-5.5-5.25a.75.75 0 0 1 0-1.08l5.5-5.25a.75.75 0 1 1 1.04 1.08L5.612 9.25H16.25A.75.75 0 0 1 17 10Z")
        end,
        text
      ])
    end
  end

  ACCOUNT_STATUS_TONES = {
    "active" => "border-emerald-800 bg-emerald-950 text-emerald-300",
    "past_due" => "border-rose-800 bg-rose-950 text-rose-300",
    "canceled" => "border-slate-700 bg-slate-900 text-slate-400"
  }.freeze

  def account_status_badge(status)
    tone = ACCOUNT_STATUS_TONES.fetch(status.to_s, ACCOUNT_STATUS_TONES["canceled"])
    status_badge(status.to_s.humanize, tone)
  end

  def verdict_badge(verdict)
    tone = VERDICT_TONES.fetch(verdict.to_s, VERDICT_TONES["unrated"])
    status_badge(verdict.to_s.humanize, tone)
  end

  def outcome_badge(outcome)
    tone = OUTCOME_TONES.fetch(outcome.to_s, OUTCOME_TONES["unknown"])
    status_badge(outcome.to_s.humanize, tone)
  end

  ACTIVITY_RESULT_TONES = {
    "info" => "border-slate-700 bg-slate-900 text-slate-400",
    "success" => "border-emerald-800 bg-emerald-950 text-emerald-300",
    "passed" => "border-emerald-800 bg-emerald-950 text-emerald-300",
    "accept" => "border-emerald-800 bg-emerald-950 text-emerald-300",
    "warning" => "border-amber-800 bg-amber-950 text-amber-300",
    "on_hold" => "border-amber-800 bg-amber-950 text-amber-300",
    "review" => "border-amber-800 bg-amber-950 text-amber-300",
    "failed" => "border-rose-800 bg-rose-950 text-rose-300",
    "reject" => "border-rose-800 bg-rose-950 text-rose-300"
  }.freeze

  def activity_result_badge(result)
    tone = ACTIVITY_RESULT_TONES.fetch(result.to_s, ACTIVITY_RESULT_TONES["info"])
    status_badge(result.to_s.humanize, tone)
  end

  LAYER_STATE_LABELS = {
    "not_enabled" => "Not enabled",
    "not_applicable" => "Not applicable",
    "succeeded" => "Verdict returned",
    "errored" => "Errored",
    "unavailable" => "Unavailable"
  }.freeze

  def layer_state_label(state)
    LAYER_STATE_LABELS.fetch(state.to_s, state.to_s.humanize)
  end

  def lead_status_badge(status)
    tone = LEAD_STATUS_TONES.fetch(status.to_s, LEAD_STATUS_TONES["received"])
    status_badge(status.to_s.humanize, tone)
  end

  def pixel_status_badge(active)
    tone = active ? ACCOUNT_STATUS_TONES["active"] : ACCOUNT_STATUS_TONES["canceled"]
    status_badge(active ? "Active" : "Inactive", tone)
  end

  def status_badge(text, tone)
    tag.span(class: "inline-flex items-center gap-1.5 rounded-full border px-2.5 py-0.5 text-xs font-semibold #{tone}") do
      safe_join([ tag.span("", class: "h-1.5 w-1.5 rounded-full bg-current"), text ])
    end
  end
end
